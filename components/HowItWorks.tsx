"use client";

import { useEffect, useRef } from "react";
import styles from "./HowItWorks.module.css";

const steps = [
  {
    title: "Crie sua conta",
    text: "Cadastre sua estética e personalize a página com seu logo, fotos e informações de contato.",
  },
  {
    title: "Configure seus serviços",
    text: "Defina preços, duração, horários de atendimento e quantos veículos sua equipe atende ao mesmo tempo.",
  },
  {
    title: "Compartilhe seu link",
    text: "Divulgue sua página no Instagram ou pelo WhatsApp. Seus clientes solicitam um horário e você aprova cada pedido.",
  },
];

export default function HowItWorks() {
  const list = useRef<HTMLOListElement>(null);

  useEffect(() => {
    if (!list.current || !("IntersectionObserver" in window)) return;
    const observer = new IntersectionObserver(entries => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.classList.add(styles.enter);
        observer.unobserve(entry.target);
      }
    }, { threshold: 0.15 });
    for (const step of list.current.children) observer.observe(step);
    return () => observer.disconnect();
  }, []);

  return (
    <section id="como-funciona" aria-labelledby="steps-title"
      className="scroll-mt-18 border-t border-white/10 bg-[#101112] lg:scroll-mt-21">
      <div className="mx-auto max-w-7xl px-4 py-16 sm:px-8 lg:py-24">
        <p className="eyebrow">Como funciona</p>
        <h2 id="steps-title" className="mt-5 mb-12 font-display text-[clamp(2rem,4.4vw,3.75rem)] leading-[1.06] font-bold tracking-[-.055em]">
          Sua estética online <span className="whitespace-nowrap text-accent">em 3 passos.</span>
        </h2>
        <ol ref={list} className="grid md:grid-cols-3">
          {steps.map(({title, text}, index) => (
            <li key={title} className={styles.step}>
              <span aria-hidden="true" className="font-display text-[44px] leading-none font-bold tracking-[-.065em] text-accent md:text-[clamp(3.5rem,5vw,4.5rem)]">
                0{index + 1}
              </span>
              <div className="md:mt-6 md:pr-6 lg:pr-10">
                <h3 className="font-display text-[1.35rem] leading-tight font-bold tracking-tight">{title}</h3>
                <p className="mt-3 text-[15px] leading-relaxed text-zinc-400">{text}</p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
