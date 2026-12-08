import { admin, secretMatches } from "../_shared/admin.ts";

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The app logs in to RevenueCat with the Supabase user id; other ids are anonymous. */
const userIds = (ids: (string | undefined)[]) => ids.filter((id): id is string => !!id && uuid.test(id));

async function save(userId: string, row: Record<string, unknown>, eventAt: string) {
  // Events can arrive out of order: never overwrite a newer one.
  const { data: current, error: readError } = await admin
    .from("subscriptions").select("event_at").eq("user_id", userId).maybeSingle();
  if (readError) throw readError;
  if (current && new Date(current.event_at) > new Date(eventAt)) return;

  const { error } = await admin.from("subscriptions").upsert({ user_id: userId, event_at: eventAt, ...row });
  // 23503: the account was deleted. Nothing to update.
  if (error && error.code !== "23503") throw error;
}

Deno.serve(async (request) => {
  if (!secretMatches(request.headers.get("Authorization"), "REVENUECAT_WEBHOOK_SECRET")) {
    return new Response("Unauthorized", { status: 401 });
  }
  try {
    const { event } = await request.json();
    const eventAt = new Date(event.event_timestamp_ms).toISOString();

    if (event.type === "TRANSFER") {
      for (const id of userIds(event.transferred_from ?? [])) await save(id, { is_active: false }, eventAt);
      for (const id of userIds(event.transferred_to ?? [])) await save(id, { is_active: true }, eventAt);
      return new Response("ok");
    }

    const entitlement = Deno.env.get("ENTITLEMENT_ID") ?? "pro";
    if (!event.entitlement_ids?.includes(entitlement)) return new Response("ignored");

    const expiresAt = event.expiration_at_ms ? new Date(event.expiration_at_ms) : null;
    const [userId] = userIds([event.app_user_id, ...(event.aliases ?? [])]);
    if (userId) {
      await save(userId, {
        is_active: event.type !== "EXPIRATION" && (!expiresAt || expiresAt > new Date()),
        product_id: event.product_id,
        expires_at: expiresAt?.toISOString() ?? null,
      }, eventAt);
    }
    return new Response("ok");
  } catch (error) {
    console.error(error);
    return new Response("error", { status: 500 });
  }
});
