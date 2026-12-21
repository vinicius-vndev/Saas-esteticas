"use client";

import { useRef, useState } from "react";
import Footer from "../components/Footer";
import FAQ from "../components/FAQ";
import Pricing from "../components/Pricing";
import HowItWorks from "../components/HowItWorks";
import Features from "../components/Features";
import Header from "../components/Header";
import "./hero.css";

const services = [
  { name: "Lavagem técnica", car: "Honda Civic", time: "09:00", price: 120 },
  { name: "Higienização interna", car: "Jeep Compass", time: "11:30", price: 320 },
  { name: "Polimento comercial", car: "VW Polo", time: "14:00", price: 490 },
];

export default function Home() {
  const modal = useRef<HTMLDialogElement>(null);
  const [intro, setIntro] = useState(false);
  const [confirmed, setConfirmed] = useState(false);

  function showDemo(start: boolean) {
    setIntro(start);
    modal.current?.showModal();
  }

  return (
    <>
      <Header onStart={() => showDemo(true)} />
      <main id="inicio" className="hero">
        <div className="stage">
          <div className="copy">
            <p className="eyebrow">Para estéticas automotivas</p>
            <h1 className="font-display">Sua agenda<br/><span className="text-accent">no controle.</span></h1>
            <p className="lead">Divulgue seus serviços, receba pedidos de agendamento e escolha quais horários confirmar. Tudo em um só lugar.</p>
            <div className="actions">
              <button className="primary" onClick={() => showDemo(true)}>Começar grátis
                <svg width="19" height="19" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="M2 10h15m-6-6 6 6-6 6"/></svg>
              </button>
              <button className="secondary" onClick={() => showDemo(false)}>
                <svg width="18" height="18" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.6" aria-hidden="true"><circle cx="10" cy="10" r="9"/><path d="M8 6.5v7l5-3.5z" fill="currentColor" stroke="none"/></svg>
                Ver demonstração
              </button>
            </div>
          </div>
          <div className="scene">
            <div className="car" />
            <button className="sample" onClick={() => showDemo(false)}>
              <span className="calendar">
                <svg width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="3"/><path d="M7 3v4m10-4v4M3 10h18m-12 5 2 2 4-4"/></svg>
              </span>
              <span><strong className="block">{confirmed ? "Agendamento confirmado" : "Novo agendamento"}</strong>
              <span className="text-zinc-400 text-xs">Lavagem técnica · 09:00</span></span>
              <span className="text-accent text-xl" aria-hidden="true">↗</span>
            </button>
          </div>
        </div>
        <Features />
        <HowItWorks />
        <Pricing onDemo={() => showDemo(false)} />
        <FAQ />
      </main>
      <Footer onDemo={() => showDemo(false)} />
      <dialog ref={modal} aria-labelledby="demo-heading" className="demo">
        <div className="flex items-center justify-between">
          <p className="eyebrow">Demonstração</p>
          <button aria-label="Fechar" className="size-10 text-2xl" onClick={() => modal.current?.close()}>×</button>
        </div>
        <h2 className="font-display text-3xl font-bold mt-3" id="demo-heading">{intro ? "Experimente o AgendaCar" : "Agenda de hoje"}</h2>
        <p className="my-4 text-sm text-zinc-400">{intro ? "O cadastro para o teste grátis de 14 dias ainda não está disponível. Enquanto isso, experimente aprovar um pedido fictício." : "Teste a aprovação de um pedido com dados fictícios."}</p>
        {services.map((service,i) => (
          <div key={service.name} className="flex flex-wrap items-center gap-3 border-t border-white/10 py-5">
            <time className="font-bold">{service.time}</time>
            <div className="grow text-sm">{service.name}<small className="block text-zinc-400">{service.car} · R$ {service.price}</small></div>
            {i || confirmed ? <span className="text-xs text-accent">Confirmado</span> : <button className="primary" onClick={() => setConfirmed(true)}>Aprovar</button>}
          </div>
        ))}
        <div aria-live="polite">{confirmed && <button className="text-sm underline" onClick={() => setConfirmed(false)}>Reiniciar demonstração</button>}</div>
      </dialog>
    </>
  );
}