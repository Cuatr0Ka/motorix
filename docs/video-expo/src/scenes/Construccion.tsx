import React from "react";
import { AbsoluteFill, Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { Entrance, SceneFrame } from "../components/Fx";
import { STACK, TarjetaLogo } from "../components/Logos";
import { theme } from "../theme";

const ETAPAS = ["PMI", "Scrum", "Spec Kit", "Jira"];
const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

const Ficha: React.FC<{ delay: number; rotulo: string; children: React.ReactNode }> = ({ delay, rotulo, children }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - delay, fps, config: theme.spring.smooth });
  return (
    <div style={{ width: 560, opacity: p, transform: `translateY(${interpolate(p, [0, 1], [70, 0]) + Math.sin((frame + delay) / 30) * 4}px) scale(${interpolate(p, [0, 1], [0.9, 1])})` }}>
      <div style={{ width: 560, height: 330, borderRadius: 26, overflow: "hidden", background: theme.colors.blanco, border: "2px solid rgba(255,255,255,0.35)", boxShadow: "0 40px 80px -20px rgba(0,0,0,0.55)", position: "relative" }}>
        {children}
      </div>
      <div style={{ marginTop: 26, textAlign: "center", fontSize: 60, fontWeight: 600, color: theme.colors.blanco, letterSpacing: "-0.01em" }}>{rotulo}</div>
    </div>
  );
};

/** Siete barras de sprint que crecen una tras otra. */
const Sprints: React.FC<{ delay: number }> = ({ delay }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <div style={{ position: "absolute", inset: 0, padding: "34px 36px", display: "flex", flexDirection: "column", justifyContent: "space-between", background: theme.colors.fondo }}>
      {Array.from({ length: 7 }).map((_, i) => {
        const p = spring({ frame: frame - delay - 6 - i * 4, fps, config: theme.spring.snappy });
        return (
          <div key={i} style={{ display: "flex", alignItems: "center", gap: 16 }}>
            <div style={{ width: 52, fontSize: 26, fontWeight: 600, color: theme.colors.tinta }}>S{i + 1}</div>
            <div style={{ flex: 1, height: 26, borderRadius: 13, background: theme.colors.linea }}>
              <div style={{ width: `${p * 100}%`, height: "100%", borderRadius: 13, background: theme.colors.vino }} />
            </div>
          </div>
        );
      })}
    </div>
  );
};

const Captura: React.FC<{ archivo: string; delay: number; base: number; origen: string }> = ({ archivo, delay, base, origen }) => {
  const frame = useCurrentFrame();
  const z = interpolate(frame, [delay, delay + 120], [base, base * 1.07], { easing: theme.ease.inOut, ...clamp });
  return <Img src={staticFile(archivo)} style={{ width: "100%", height: "100%", objectFit: "cover", transform: `scale(${z})`, transformOrigin: origen }} />;
};

// Tiempos (cuadros) de la escena de 10 s: primero el stack y después las pruebas de cómo se construyó.
const FIN_STACK = 128;
const INICIO_PRUEBAS = 138;

/** 35–45 s: metodología, logos de las tecnologías y tres pruebas de cómo se construyó. */
export const Construccion: React.FC = () => {
  const frame = useCurrentFrame();
  // El stack sale rápido (10 cuadros) antes de que entren las pruebas.
  const salida = interpolate(frame, [FIN_STACK, FIN_STACK + 9], [1, 0], { easing: theme.ease.in, ...clamp });
  const baja = interpolate(frame, [FIN_STACK, FIN_STACK + 9], [0, -30], { easing: theme.ease.in, ...clamp });
  return (
    <SceneFrame tono="vino">
      <AbsoluteFill style={{ alignItems: "center", paddingTop: 70 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 30, fontSize: 96, fontWeight: 700, color: theme.colors.blanco, letterSpacing: "-0.03em" }}>
          {ETAPAS.map((e, i) => (
            <React.Fragment key={e}>
              {i > 0 ? <Entrance delay={i * 7} style={{ color: theme.colors.rosa }}>·</Entrance> : null}
              <Entrance delay={4 + i * 7} config={theme.spring.snappy}>{e}</Entrance>
            </React.Fragment>
          ))}
        </div>

        {frame < INICIO_PRUEBAS ? (
          <div style={{ marginTop: 70, display: "flex", flexDirection: "column", gap: 30, opacity: salida, transform: `translateY(${baja}px)` }}>
            <div style={{ display: "flex", gap: 30, justifyContent: "center" }}>
              {STACK.slice(0, 5).map((t, i) => <TarjetaLogo key={t.nombre} tec={t} delay={30 + i * 6} />)}
            </div>
            <div style={{ display: "flex", gap: 30, justifyContent: "center" }}>
              {STACK.slice(5).map((t, i) => <TarjetaLogo key={t.nombre} tec={t} delay={62 + i * 6} />)}
            </div>
          </div>
        ) : (
          <div style={{ marginTop: 100, display: "flex", gap: 60, alignItems: "flex-start" }}>
            <Ficha delay={INICIO_PRUEBAS + 4} rotulo="7 sprints entregados"><Sprints delay={INICIO_PRUEBAS + 4} /></Ficha>
            <Ficha delay={INICIO_PRUEBAS + 50} rotulo="Reporte en Notion"><Captura archivo="img/notion.png" delay={INICIO_PRUEBAS + 50} base={1.18} origen="50% 0%" /></Ficha>
            <Ficha delay={INICIO_PRUEBAS + 96} rotulo="Código en GitHub"><Captura archivo="img/repo.png" delay={INICIO_PRUEBAS + 96} base={1.55} origen="72% 42%" /></Ficha>
          </div>
        )}
      </AbsoluteFill>
    </SceneFrame>
  );
};
