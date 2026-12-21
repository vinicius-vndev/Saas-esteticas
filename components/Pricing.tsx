const benefits = [
  "Página personalizada com link próprio",
  "Catálogo de serviços e preços",
  "Agenda com aprovação de pedidos",
  "Limite de veículos por horário",
  "Histórico de clientes e veículos",
  "Controle financeiro e indicadores",
];

export default function Pricing({ onDemo }: { onDemo: () => void }) {
  return (
    <section id="planos" aria-labelledby="pricing-title"
      className="scroll-mt-18 border-t border-white/10 px-4 py-16 sm:px-8 lg:scroll-mt-21 lg:py-24">
      <div className="mx-auto max-w-4xl">
        <p className="eyebrow justify-center after:h-0.5 after:w-8 after:bg-current">Plano único</p>
        <h2 id="pricing-title" className="mt-5 mb-10 text-center font-display text-[clamp(2rem,4.4vw,3.75rem)] leading-[1.06] font-bold tracking-[-.055em]">
          Teste grátis por <span className="whitespace-nowrap text-accent">14 dias.</span>
        </h2>
        <div className="grid overflow-hidden rounded-3xl border border-accent/30 bg-[#141416] shadow-[0_10px_80px_#b9ff3609] md:grid-cols-[.9fr_1.1fr]">
          <div className="flex flex-col justify-center bg-linear-to-br from-accent/10 to-transparent p-6 sm:p-10">
            <p className="text-sm font-medium text-zinc-300">Após o teste, a assinatura custa</p>
            <p className="mt-3 flex items-baseline gap-2 font-display font-bold">
              <span className="text-xl">R$</span>
              <span className="text-[clamp(3.25rem,7vw,4.5rem)] leading-none tracking-[-.06em]">59,90</span>
              <span className="font-sans text-base font-normal text-zinc-400">/mês</span>
            </p>
            <button className="primary mt-7 w-full" onClick={onDemo}>
              Ver demonstração
              <svg width="19" height="19" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                <path d="M2 10h15m-6-6 6 6-6 6"/>
              </svg>
            </button>
            <p className="mt-3 text-center text-xs leading-5 text-zinc-400">A demonstração não inicia o período de teste.</p>
          </div>
          <div className="border-t border-white/10 p-6 sm:p-10 md:border-t-0 md:border-l">
            <h3 className="font-display text-xl font-bold tracking-tight">O que está incluído</h3>
            <ul className="mt-5 space-y-3.5">
              {benefits.map(benefit => (
                <li key={benefit} className="flex items-start gap-3 text-[15px] leading-6 text-zinc-300">
                  <svg aria-hidden="true" className="mt-0.5 size-5 shrink-0 text-accent" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                    <path d="m4 10 4 4 8-9"/>
                  </svg>
                  {benefit}
                </li>
              ))}
            </ul>
          </div>
        </div>
      </div>
    </section>
  );
}
