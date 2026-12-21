import "@fontsource-variable/inter/index.css";
import "@fontsource-variable/space-grotesk/index.css";
import "./globals.css";

export const metadata = { title: "AgendaCar | Agendamentos para estÃ©ticas automotivas" };

export default function Layout({ children }: { children: React.ReactNode }) {
  return <html lang="pt-BR"><body>{children}</body></html>;
}
