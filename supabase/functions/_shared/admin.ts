import { createClient } from "npm:@supabase/supabase-js@2";

// Hosted projects expose secret keys as JSON. Local and older projects only have the service role key.
const secretKeys = Deno.env.get("SUPABASE_SECRET_KEYS");
const secretKey = (secretKeys && JSON.parse(secretKeys).default) || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

/** Client with the service role. It bypasses RLS: filter by user explicitly. */
export const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  secretKey,
  { auth: { persistSession: false } },
);

export function secretMatches(received: string | null, name: string): boolean {
  const expected = Deno.env.get(name);
  return Boolean(expected) && received === expected;
}
