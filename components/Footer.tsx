import { sections } from "./sections";

export default function Footer({ onDemo }: { onDemo: () => void }) {
  return (
    <footer id="rodape" className="border-t border-white/10 bg-ink text-sm">
      <div className="mx-auto max-w-7xl px-5 sm:px-8">
        <div className="flex flex-col gap-7 py-10 sm:py-14 lg:flex-row lg:items-center lg:justify-between">
          <div>
            <a href="#inicio" aria-label="AgendaCar, início" className="brand block" />
            <p className="mt-4 text-zinc-400">Agendamentos para estéticas automotivas.</p>
          </div>
          <nav aria-label="Rodapé" className="grid grid-cols-2 gap-x-5 sm:flex sm:gap-7">
            {Object.entries(sections).map(([label, href]) => (
              <a key={href} href={href}
                className="py-3 font-medium text-zinc-300 transition-colors hover:text-accent">
                {label}
              </a>
            ))}
          </nav>
          <button onClick={onDemo}
            className="flex items-center justify-center gap-3 rounded-full border border-accent/40 px-5 py-3 font-semibold text-accent transition-colors hover:bg-accent hover:text-ink sm:w-fit">
            Ver demonstração
            <svg aria-hidden="true" width="18" height="18" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.8">
              <path d="M3 10h14m-6-6 6 6-6 6"/>
            </svg>
          </button>
        </div>
        <div className="flex items-center justify-between gap-2 border-t border-white/10 py-5 text-xs text-zinc-400 sm:text-sm">
          <small className="text-inherit">© {new Date().getFullYear()} AgendaCar</small>
          <a href="#inicio" className="flex items-center gap-2 py-3 transition-colors hover:text-accent">
            Voltar ao topo
            <svg aria-hidden="true" width="16" height="16" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.8" className="text-accent">
              <path d="M10 18V2M3 9l7-7 7 7"/>
            </svg>
          </a>
        </div>
      </div>
    </footer>
  );
}
