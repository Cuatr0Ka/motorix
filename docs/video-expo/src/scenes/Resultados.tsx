import React from "react";
import { AbsoluteFill, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { Entrance, SceneFrame, miles } from "../components/Fx";
import { theme } from "../theme";

type Icono = "historias" | "pruebas" | "sprints";

const Glifo: React.FC<{ tipo: Icono }> = ({ tipo }) => (
  <svg viewBox="0 0 24 24" width="100%" height="100%" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
    {tipo === "historias" ? (
      <>
        <rect x="4" y="3.5" width="16" height="17" rx="2.5" />
        <path d="M8 9h8M8 13h8M8 17h5" />
      </>
    ) : null}
    {tipo === "pruebas" ? (
      <>
        <path d="M12 3l7.5 3v5.5c0 4.4-3.2 7.9-7.5 9.5-4.3-1.6-7.5-5.1-7.5-9.5V6z" />
        <path d="M8.8 12.3l2.2 2.2 4.3-4.6" />
      </>
    ) : null}
    {tipo === "sprints" ? (
      <>
        <path d="M20 12a8 8 0 1 1-2.6-5.9" />
        <path d="M20 4v4.5h-4.5" />
        <path d="M12 8v4l2.6 1.6" />
      </>
    ) : null}
  </svg>
);

const CIFRAS: { valor: number; rotulo: string; icono: Icono; delay: number }[] = [
  { valor: 44, rotulo: "historias", icono: "historias", delay: 14 },
  { valor: 2022, rotulo: "pruebas", icono: "pruebas", delay: 104 },
  { valor: 7, rotulo: "sprints", icono: "sprints", delay: 194 },
];

/** Tarjeta de una cifra: encabezado vino con ícono y el número grande sobre fondo blanco. */
const Tarjeta: React.FC<{ valor: number; rotulo: string; icono: Icono; delay: number }> = ({ valor, rotulo, icono, delay }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const cuenta = spring({ frame: frame - delay - 6, fps, config: { damping: 30, stiffness: 60 } });
  const entra = spring({ frame: frame - delay, fps, config: theme.spring.bouncy });
  const flota = Math.sin((frame - delay) / 26) * 5;
  return (
    <div
      style={{
        width: 560, borderRadius: 40, overflow: "hidden", background: theme.colors.blanco, border: `2px solid ${theme.colors.linea}`,
        boxShadow: "0 50px 90px -30px rgba(111,52,57,0.55)", opacity: Math.min(1, entra),
        transform: `translateY(${interpolate(entra, [0, 1], [90, 0]) + flota}px) scale(${interpolate(entra, [0, 1], [0.8, 1])})`,
      }}
    >
      <div style={{ height: 150, background: theme.colors.vino, display: "flex", alignItems: "center", justifyContent: "center", color: theme.colors.blanco }}>
        <div style={{ width: 92, height: 92 }}><Glifo tipo={icono} /></div>
      </div>
      <div style={{ padding: "26px 20px 38px", textAlign: "center" }}>
        <div style={{ fontSize: 176, lineHeight: 1.12, fontWeight: 700, color: theme.colors.vino, letterSpacing: "-0.04em", fontVariantNumeric: "tabular-nums" }}>
          {miles(valor * cuenta)}
        </div>
        <div style={{ marginTop: 6, fontSize: 84, fontWeight: 600, color: theme.colors.tinta }}>{rotulo}</div>
      </div>
    </div>
  );
};

/** 45–55 s: tres tarjetas separadas, una cifra en cada una, que entran una tras otra. */
export const Resultados: React.FC = () => (
  <SceneFrame tono="claro">
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center" }}>
      <Entrance style={{ position: "absolute", top: 70, fontSize: 70, fontWeight: 600, color: theme.colors.vino, letterSpacing: "-0.02em" }}>Resultados</Entrance>
      <div style={{ display: "flex", gap: 70, marginTop: 70 }}>
        {CIFRAS.map((c) => (
          <Tarjeta key={c.rotulo} {...c} />
        ))}
      </div>
    </AbsoluteFill>
  </SceneFrame>
);
