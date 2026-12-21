const features = [
  {
    title: "Site personalizado",
    text: "Mostre fotos, serviços e preços em uma página com a sua marca. Compartilhe o link no Instagram ou pelo WhatsApp.",
    icon: <><rect x="2" y="4" width="20" height="16" rx="3"/><path d="M2 9h20M6 6.5h.1M9 6.5h.1M7 9v11"/></>,
  },
  {
    title: "Agenda inteligente",
    text: "Defina quantos veículos pode atender ao mesmo tempo e aprove cada pedido antes de confirmar o horário.",
    icon: <><rect x="3" y="5" width="18" height="16" rx="3"/><path d="M7 3v4m10-4v4M3 10h18m-12 5 2 2 4-4"/></>,
  },
  {
    title: "Gestão de clientes",
    text: "Encontre o contato de cada cliente, os veículos cadastrados e o histórico de serviços de cada carro.",
    icon: <><circle cx="9" cy="8" r="4"/><path d="M2 21v-2a5 5 0 0 1 5-5h4a5 5 0 0 1 5 5v2M16 4a4 4 0 0 1 0 8m2 3a5 5 0 0 1 4 5v1"/></>,
  },
  {
    title: "Controle financeiro",
    text: "Confira quanto entrou no dia e acompanhe o faturamento da sua estética ao longo do mês.",
    icon: <><path d="M20 8V6H5a2 2 0 0 1 0-4h13v4M3 4v14a3 3 0 0 0 3 3h14v-5"/><rect x="14" y="10" width="8" height="6" rx="2"/><path d="M17 13h.1"/></>,
  },
  {
    title: "Gestão de serviços",
    text: "Cadastre cada serviço com preço e duração. Assim, a agenda reserva o tempo certo para cada atendimento.",
    icon: <><path d="M4 3v8m0 4v6M12 3v2m0 4v12M20 3v11m0 4v3"/><circle cx="4" cy="13" r="2"/><circle cx="12" cy="7" r="2"/><circle cx="20" cy="16" r="2"/></>,
  },
  {
    title: "Dashboard",
    text: "Veja os horários mais procurados, os serviços mais vendidos e quantos atendimentos sua equipe realizou.",
    icon: <path d="M3 3v16a2 2 0 0 0 2 2h16M8 16v-5m5 5V5m5 11V8"/>,
  },
];

export default function Features() {
  return (
    <section id="funcionalidades" aria-labelledby="features-title"
      className="scroll-mt-18 border-t border-white/10 lg:scroll-mt-21">
      <div className="mx-auto max-w-7xl px-4 py-14 sm:px-8 lg:py-20">
        <p className="eyebrow">Funcionalidades</p>
        <h2 id="features-title" className="mt-5 mb-10 font-display text-[clamp(2rem,4.4vw,3.75rem)] leading-[1.06] font-bold tracking-[-.055em]">
          Tudo que sua estética<br/> precisa <span className="text-accent">em um só lugar.</span>
        </h2>
        <ul className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {features.map(({ title, text, icon }) => (
            <li key={title} className="group rounded-2xl border border-white/10 bg-[#141416] p-6 hover:border-accent/40 hover:shadow-[inset_0_0_60px_#b9ff3609] motion-safe:transition motion-safe:duration-300 xl:p-7">
              <div className="mb-5 grid size-11 place-items-center rounded-xl bg-accent/10 text-accent group-hover:bg-accent/20">
                <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.65" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                  {icon}
                </svg>
              </div>
              <h3 className="font-display text-[1.35rem] font-bold tracking-tight">{title}</h3>
              <p className="mt-2 text-[15px] leading-relaxed text-zinc-400">{text}</p>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
