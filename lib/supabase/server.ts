import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { supabaseConfig } from "./config";
import type { Database } from "./database.types";

export async function createClient() {
  const store = await cookies();
  const { url, key } = supabaseConfig();

  return createServerClient<Database>(url, key, {
    cookies: {
      getAll: () => store.getAll(),
      setAll(changes) {
        try {
          for (const { name, value, options } of changes) {
            store.set(name, value, options);
          }
        } catch (error) {
          // Em Server Components, o proxy cuida da renovação da sessão.
          if (!(error instanceof Error && error.message.includes("Cookies can only be modified"))) {
            throw error;
          }
        }
      },
    },
  });
}
