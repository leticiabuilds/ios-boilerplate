import { admin } from "../_shared/admin.ts";
import { signES256 } from "../_shared/apple.ts";

/** Revokes Sign in with Apple, as Apple requires when an account is deleted. */
async function revokeApple(authorizationCode: string): Promise<void> {
  const keyId = Deno.env.get("APPLE_SIGNIN_KEY_ID");
  const key = Deno.env.get("APPLE_SIGNIN_PRIVATE_KEY");
  const teamId = Deno.env.get("APPLE_TEAM_ID");
  const clientId = Deno.env.get("APPLE_BUNDLE_ID");
  if (!keyId || !key || !teamId || !clientId) throw new Error("Apple secrets are not set");

  const now = Math.floor(Date.now() / 1000);
  const clientSecret = await signES256(key, keyId, {
    iss: teamId,
    iat: now,
    exp: now + 300,
    aud: "https://appleid.apple.com",
    sub: clientId,
  });
  const post = async (path: string, params: Record<string, string>) => {
    const response = await fetch(`https://appleid.apple.com/auth/${path}`, {
      method: "POST",
      body: new URLSearchParams({ client_id: clientId, client_secret: clientSecret, ...params }),
    });
    if (!response.ok) throw new Error(`Apple ${path} failed with ${response.status}`);
    return response;
  };

  const tokens = await (await post("token", { grant_type: "authorization_code", code: authorizationCode })).json();
  await post("revoke", { token: tokens.refresh_token, token_type_hint: "refresh_token" });
}

Deno.serve(async (request) => {
  const jwt = request.headers.get("Authorization")?.replace("Bearer ", "") ?? "";
  const { data: { user } } = await admin.auth.getUser(jwt);
  if (!user) return new Response("Unauthorized", { status: 401 });

  try {
    const body = await request.json().catch(() => ({}));
    if (user.app_metadata.providers?.includes("apple")) {
      if (!body.appleAuthorizationCode) return new Response("Missing Apple code", { status: 400 });
      await revokeApple(body.appleAuthorizationCode);
    }

    const avatars = admin.storage.from("avatars");
    const { data: files, error: listError } = await avatars.list(user.id);
    if (listError) throw listError;
    if (files.length) {
      const { error } = await avatars.remove(files.map((file) => `${user.id}/${file.name}`));
      if (error) throw error;
    }

    // Rows in every table are removed by "on delete cascade".
    const { error } = await admin.auth.admin.deleteUser(user.id);
    if (error) throw error;
    return new Response(null, { status: 204 });
  } catch (error) {
    console.error(error);
    return new Response("Could not delete the account", { status: 500 });
  }
});
