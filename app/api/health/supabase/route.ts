import { createClient } from "../../../../lib/supabase/server";

export async function GET() {
  if (process.env.NODE_ENV !== "development") {
    return new Response(null, { status: 404 });
  }

  const supabase = await createClient();
  const { error } = await supabase.from("services").select("id", { head: true }).limit(1);
  return Response.json({ connected: !error }, {
    status: error ? 503 : 200,
    headers: { "Cache-Control": "no-store" },
  });
}
