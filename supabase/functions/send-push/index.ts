import { admin, secretMatches } from "../_shared/admin.ts";
import { signES256 } from "../_shared/apple.ts";

// Below the API's row limit. The schedule picks up the rest a minute later.
const batchSize = 500;
const concurrency = 20;

const hosts: Record<string, string> = {
  production: "https://api.push.apple.com",
  sandbox: "https://api.sandbox.push.apple.com",
};

/** Apple accepts a provider token for 60 minutes and refuses to see it replaced every few minutes. */
async function providerToken(key: string, keyId: string, teamId: string): Promise<string> {
  const { data } = await admin.from("apns_token").select("token, issued_at").maybeSingle();
  if (data && Date.now() - new Date(data.issued_at).getTime() < 40 * 60 * 1000) return data.token;

  const issuedAt = new Date();
  const token = await signES256(key, keyId, { iss: teamId, iat: Math.floor(issuedAt.getTime() / 1000) });
  const { error } = await admin.from("apns_token").upsert({ id: true, token, issued_at: issuedAt.toISOString() });
  if (error) throw error;
  return token;
}

Deno.serve(async (request) => {
  if (!secretMatches(request.headers.get("x-push-secret"), "PUSH_SECRET")) {
    return new Response("Unauthorized", { status: 401 });
  }
  const keyId = Deno.env.get("APNS_KEY_ID");
  const key = Deno.env.get("APNS_PRIVATE_KEY");
  const teamId = Deno.env.get("APPLE_TEAM_ID");
  const topic = Deno.env.get("APPLE_BUNDLE_ID");
  if (!keyId || !key || !teamId || !topic) {
    return new Response("APNs secrets are not set", { status: 500 });
  }
  const token = await providerToken(key, keyId, teamId);

  const { data: pending, error } = await admin.rpc("claim_notifications", { batch_size: batchSize });
  if (error) return new Response(error.message, { status: 500 });

  let delivered = 0;
  let failed = 0;

  async function send(notification: { user_id: string; title: string; body: string; url: string | null }) {
    const { data: devices } = await admin
      .from("devices")
      .select("token, environment")
      .eq("user_id", notification.user_id);

    for (const device of devices ?? []) {
      try {
        const response = await fetch(`${hosts[device.environment]}/3/device/${device.token}`, {
          method: "POST",
          headers: {
            authorization: `bearer ${token}`,
            "apns-topic": topic!,
            "apns-push-type": "alert",
          },
          body: JSON.stringify({
            aps: { alert: { title: notification.title, body: notification.body }, sound: "default" },
            url: notification.url,
          }),
        });
        if (response.ok) {
          delivered++;
          continue;
        }
        failed++;
        const reason = (await response.json().catch(() => ({}))).reason;
        console.error(`APNs ${response.status}: ${reason}`);
        if (response.status === 410 || reason === "BadDeviceToken") {
          await admin.from("devices").delete().eq("token", device.token);
        }
      } catch (error) {
        failed++;
        console.error(error);
      }
    }
  }

  for (let start = 0; start < pending.length; start += concurrency) {
    await Promise.all(pending.slice(start, start + concurrency).map(send));
  }
  return Response.json({ notifications: pending.length, delivered, failed });
});
