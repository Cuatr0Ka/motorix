import React from "react";
import { interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import iconos from "../iconos.json";
import { theme } from "../theme";

type Tecnologia = { nombre: string; ruta?: string };

// Las nueve tecnologías del stack. Spec Kit no tiene logo en simple-icons: se dibuja el mismo glifo de lista con marca del cartel.
export const STACK: Tecnologia[] = [
  { nombre: "Flutter", ruta: iconos.flutter },
  { nombre: "Node.js", ruta: iconos.node },
  { nombre: "MySQL", ruta: iconos.mysql },
  { nombre: "TiDB Cloud", ruta: iconos.tidb },
  { nombre: "Render", ruta: iconos.render },
  { nombre: "GitHub", ruta: iconos.github },
  { nombre: "Jira", ruta: iconos.jira },
  { nombre: "Notion", ruta: iconos.notion },
  { nombre: "Spec Kit" },
];

const GlifoSpecKit: React.FC<{ color: string }> = ({ color }) => (
  <svg viewBox="0 0 24 24" width="100%" height="100%" fill="none" stroke={color} strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
    <path d="M7 3h7l4 4v14H7z" />
    <path d="M14 3v4h4" />
    <path d="M9.5 13.5l2 2 3.5-4" />
    <path d="M9.5 18h5" />
  </svg>
);

/** Tarjeta con el logo de una tecnología (en vino) y su nombre debajo. */
export const TarjetaLogo: React.FC<{ tec: Tecnologia; delay: number; ancho?: number; alto?: number }> = ({ tec, delay, ancho = 330, alto = 245 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - delay, fps, config: theme.spring.bouncy });
  const flota = Math.sin((frame + delay * 3) / 28) * 4;
  return (
    <div
      style={{
        width: ancho, height: alto, borderRadius: 30, background: theme.colors.fondo, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 20,
        boxShadow: "0 30px 60px -22px rgba(0,0,0,0.55)", border: "2px solid rgba(255,255,255,0.5)",
        opacity: Math.min(1, p), transform: `translateY(${interpolate(p, [0, 1], [50, 0]) + flota}px) scale(${interpolate(p, [0, 1], [0.7, 1])})`,
      }}
    >
      <div style={{ width: 112, height: 112 }}>
        {tec.ruta ? (
          <svg viewBox="0 0 24 24" width="100%" height="100%" fill={theme.colors.vino}>
            <path d={tec.ruta} />
          </svg>
        ) : (
          <GlifoSpecKit color={theme.colors.vino} />
        )}
      </div>
      <div style={{ fontSize: 46, fontWeight: 600, color: theme.colors.tinta, letterSpacing: "-0.01em" }}>{tec.nombre}</div>
    </div>
  );
};
