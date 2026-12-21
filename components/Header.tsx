"use client";

import { useRef, useState } from "react";

import { sections } from "./sections";

export default function Header({ onStart }: { onStart: () => void }) {
  const [open, setOpen] = useState(false);
  const dialog = useRef<HTMLDialogElement>(null);
  const toggle = useRef<HTMLButtonElement>(null);

  function closeMenu() {
    if (open) toggle.current?.focus();
    setOpen(false);
  }

  function previewLogin() {
    closeMenu();

    dialog.current?.showModal();
  }

  const items = Object.entries(sections).map(([label, href]) => (
    <a key={label} href={href} onClick={closeMenu}
      className="py-3 text-left text-zinc-300 transition-colors hover:text-accent">
      {label}
    </a>
  ));

  return (
    <>
      {open && <button aria-label="Fechar navegação" tabIndex={-1}
        className="fixed inset-0 z-30 bg-black/50 lg:hidden" onClick={closeMenu} />}
      <header className="fixed inset-x-0 top-0 z-40 border-b border-white/10 bg-ink/90 text-sm font-medium backdrop-blur-xl"
        onKeyDown={e => { if (e.key === "Escape") closeMenu(); }}>
        <div className="mx-auto flex h-18 max-w-7xl items-center justify-between gap-2 px-4 sm:px-8 lg:h-21">
          <a href="/" aria-label="AgendaCar, início" className="brand shrink-0" />
          <nav aria-label="Principal" className="hidden gap-6 lg:flex xl:gap-9">{items}</nav>
          <div className="flex items-center gap-2 sm:gap-6">
            <button onClick={previewLogin} className="hidden hover:text-accent lg:block">Entrar</button>
            <button onClick={() => { closeMenu(); onStart(); }}
              className="flex h-10 items-center gap-3 whitespace-nowrap rounded-full bg-accent px-3 text-xs font-bold text-ink transition hover:bg-lime-200 sm:h-11 sm:px-5 sm:text-sm">
              Começar grátis
              <svg aria-hidden="true" className="hidden size-4 sm:block" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2">
                <path d="M3 10h14m-6-6 6 6-6 6"/>
              </svg>
            </button>
            <button ref={toggle} aria-expanded={open} aria-controls="mobile"
              aria-label={open ? "Fechar menu" : "Abrir menu"} onClick={() => setOpen(!open)}
              className="grid size-10 place-items-center lg:hidden">
              <svg aria-hidden="true" width="24" height="24" stroke="currentColor" strokeWidth="2">
                <path d={open ? "M5 5l14 14M5 19L19 5" : "M2 8h20M2 16h20"} />
              </svg>
            </button>
          </div>
        </div>
        <nav id="mobile" aria-label="Principal móvel" hidden={!open}
          className="max-h-[calc(100dvh-72px)] overflow-auto border-t border-white/10 px-6 py-3 lg:hidden">
          <div className="flex flex-col">{items}
            <button className="border-t border-white/10 py-4 text-left text-accent" onClick={previewLogin}>Entrar</button>
          </div>
        </nav>
      </header>
      <dialog ref={dialog} aria-labelledby="preview-title"
        className="m-auto w-[min(90%,420px)] rounded-2xl border border-white/10 bg-zinc-900 p-7 text-white backdrop:bg-black/75">
        <p className="text-xs font-bold uppercase tracking-widest text-accent">Prévia do AgendaCar</p>
        <h2 className="mt-3 font-display text-3xl font-bold" id="preview-title">Entrar</h2>
        <p className="my-5 text-zinc-300">O acesso ao painel do proprietário estará disponível em uma próxima etapa.</p>
        <button className="rounded-full bg-accent px-5 py-2 font-semibold text-ink" onClick={() => dialog.current?.close()}>Fechar</button>
      </dialog>
    </>
  );
}