const questions = [
  {
    question: "Como meus clientes solicitam um horário?",
    answer: "Você compartilha o link da sua estética pelo WhatsApp ou Instagram. Na sua página, o cliente consulta os preços, escolhe um serviço e solicita uma data e um horário disponíveis.",
  },
  {
    question: "O agendamento é confirmado automaticamente?",
    answer: "Não. Cada pedido fica pendente até você aprovar ou recusar. Enquanto aguarda sua decisão, ele reserva uma vaga. Se você recusar, a vaga volta a ficar disponível.",
  },
  {
    question: "Posso atender mais de um veículo por vez?",
    answer: "Sim. Você define quantos veículos consegue atender ao mesmo tempo. Se o limite for dois e já houver dois carros agendados das 9h às 10h, um terceiro cliente só poderá escolher um horário com vaga.",
  },
  {
    question: "Posso personalizar a página da minha estética?",
    answer: "Sim. Você pode incluir seu logo, fotos dos trabalhos e dados de contato. Para cada serviço, você define o preço e a duração.",
  },
  {
    question: "Quanto custa o AgendaCar?",
    answer: "O plano único custa R$ 59,90 por mês e inclui todos os recursos apresentados nesta página. Quando o cadastro abrir, você poderá testar o AgendaCar por 14 dias grátis antes de assinar.",
  },
  {
    question: "A demonstração inicia os 14 dias grátis?",
    answer: "Não. A demonstração usa dados fictícios para você experimentar a aprovação de pedidos. O cadastro para o teste de 14 dias ainda não está disponível.",
  },
];

export default function FAQ() {
  return (
    <section id="faq" aria-labelledby="faq-title"
      className="scroll-mt-18 border-t border-white/10 bg-[#101112] lg:scroll-mt-21">
      <div className="mx-auto grid max-w-7xl gap-9 px-4 py-16 sm:px-8 lg:grid-cols-[2fr_3fr] lg:gap-16 lg:py-24">
        <div>
          <p className="eyebrow">FAQ</p>
          <h2 id="faq-title" className="mt-5 font-display text-[clamp(2rem,4.4vw,3.75rem)] leading-[1.06] font-bold tracking-[-.055em]">
            Perguntas <span className="text-accent lg:block">frequentes.</span>
          </h2>
        </div>
        <div className="divide-y divide-white/10 border-y border-white/10">
          {questions.map(({ question, answer }, index) => (
            <details key={question} open={index === 0} className="group">
              <summary className="flex scroll-mt-24 cursor-pointer list-none items-center justify-between gap-4 py-5 font-display text-lg leading-snug font-semibold hover:text-accent [&::-webkit-details-marker]:hidden">
                {question}
                <svg aria-hidden="true" className="size-5 shrink-0 text-accent" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round">
                  <path d="M3 10h14" />
                  <path d="M10 3v14" className="group-open:opacity-0 motion-safe:transition-opacity" />
                </svg>
              </summary>
              <p className="pb-6 text-[15px] leading-relaxed text-zinc-400 sm:pr-10">{answer}</p>
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}
