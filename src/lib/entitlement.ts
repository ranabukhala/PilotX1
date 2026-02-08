import type { SupabaseClient } from "@supabase/supabase-js";

export type Entitlement = "free" | "pro";

/**
 * Determines user entitlement from subscriptions.
 * Pro: has a row in public.subscriptions with status in ('trialing','active')
 * and (current_period_end is null OR current_period_end > now()).
 * Otherwise: free.
 */
export async function getEntitlement(
  supabase: SupabaseClient,
  userId: string
): Promise<Entitlement> {
  const { data: rows } = await supabase
    .from("subscriptions")
    .select("id, current_period_end")
    .eq("user_id", userId)
    .in("status", ["trialing", "active"]);

  if (!rows?.length) return "free";
  const now = new Date();
  const hasActive = rows.some(
    (r) =>
      r.current_period_end == null || new Date(r.current_period_end) > now
  );
  return hasActive ? "pro" : "free";
}
