import React from "react";
import { AbsoluteFill, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { theme } from "../theme";

const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

/** Fondo con dos manchas de color que se mueven despacio (nunca un fondo plano). */
export const BgMesh: React.FC<{ tono: "vino" | "claro" }> = ({ tono }) => {
  const frame = useCurrentFrame();
  const d1 = Math.sin(frame / 55) * 50;
  const d2 = Math.cos(frame / 70) * 40;
  const vino = tono === "vino";
  return (
    <AbsoluteFill style={{ background: vino ? theme.colors.vino : theme.colors.fondo }}>
      <div
        style={{
          position: "absolute", width: 1300, height: 1300, borderRadius: "50%", top: -560, left: -320 + d1, filter: "blur(60px)",
          background: `radial-gradient(circle, ${vino ? "#FFFFFF2E" : theme.colors.vino + "33"}, transparent 62%)`,
        }}
      />
      <div
        style={{
          position: "absolute", width: 1000, height: 1000, borderRadius: "50%", bottom: -460, right: -260 - d2, filter: "blur(70px)",
          background: `radial-gradient(circle, ${vino ? theme.colors.vinoOscuro + "AA" : theme.colors.vino + "22"}, transparent 65%)`,
        }}
      />
    </AbsoluteFill>
  );
};

/** Corrección de color sobre todo el contenido: unifica las capturas con la paleta. */
export const Grade: React.FC<{ tono: "vino" | "claro" }> = ({ tono }) => (
  <AbsoluteFill style={{ pointerEvents: "none" }}>
    <AbsoluteFill style={{ backgroundColor: theme.colors.vino, mixBlendMode: "soft-light", opacity: tono === "vino" ? 0.2 : 0.12 }} />
    <AbsoluteFill style={{ background: `linear-gradient(180deg, rgba(0,0,0,${tono === "vino" ? 0.1 : 0.03}), transparent 28%, transparent 72%, rgba(0,0,0,${tono === "vino" ? 0.18 : 0.04}))` }} />
  </AbsoluteFill>
);

/** Grano de película procedural, sin archivos. */
export const Grain: React.FC<{ tono: "vino" | "claro" }> = ({ tono }) => {
  const frame = useCurrentFrame();
  const noise = `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='220' height='220'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.9' numOctaves='2'/%3E%3C/filter%3E%3Crect width='220' height='220' filter='url(%23n)' opacity='0.5'/%3E%3C/svg%3E")`;
  return (
    <AbsoluteFill
      style={{
        pointerEvents: "none", backgroundImage: noise, backgroundSize: "220px",
        backgroundPosition: `${(frame * 7) % 220}px ${(frame * 13) % 220}px`,
        opacity: tono === "vino" ? 0.06 : 0.05, mixBlendMode: tono === "vino" ? "overlay" : "multiply",
      }}
    />
  );
};

export const Vignette: React.FC<{ tono: "vino" | "claro" }> = ({ tono }) => (
  <AbsoluteFill style={{ pointerEvents: "none", background: `radial-gradient(ellipse at center, transparent 56%, rgba(0,0,0,${tono === "vino" ? 0.22 : 0.07}) 100%)` }} />
);

/**
 * Marco de cada escena con las cinco capas: malla, contenido, corrección de color, grano y viñeta.
 * La salida es más rápida que la entrada (10 cuadros) y solo mueve el contenido, no el fondo.
 */
export const SceneFrame: React.FC<{ tono: "vino" | "claro"; children: React.ReactNode }> = ({ tono, children }) => {
  const frame = useCurrentFrame();
  const { durationInFrames } = useVideoConfig();
  const salida = [durationInFrames - 10, durationInFrames - 1];
  const o = interpolate(frame, salida, [1, 0], { easing: theme.ease.in, ...clamp });
  const y = interpolate(frame, salida, [0, -40], { easing: theme.ease.in, ...clamp });
  const s = interpolate(frame, salida, [1, 1.04], { easing: theme.ease.in, ...clamp });
  return (
    <AbsoluteFill style={{ fontFamily: theme.fonts.base }}>
      <BgMesh tono={tono} />
      <AbsoluteFill style={{ opacity: o, transform: `translateY(${y}px) scale(${s})` }}>{children}</AbsoluteFill>
      <Grade tono={tono} />
      <Grain tono={tono} />
      <Vignette tono={tono} />
    </AbsoluteFill>
  );
};

/** Entrada con tres propiedades a la vez: opacidad, subida y escala. */
export const Entrance: React.FC<{ delay?: number; children: React.ReactNode; style?: React.CSSProperties; config?: { damping: number; stiffness: number; mass: number } }> = ({
  delay = 0, children, style, config = theme.spring.smooth,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - delay, fps, config });
  return (
    <div style={{ opacity: p, transform: `translateY(${interpolate(p, [0, 1], [40, 0])}px) scale(${interpolate(p, [0, 1], [0.94, 1])})`, ...style }}>
      {children}
    </div>
  );
};

/** Texto que aparece palabra por palabra; `resaltar` marca palabras con otro color. */
export const WordReveal: React.FC<{
  texto: string; delay?: number; cada?: number; hueco?: number; resaltar?: number[]; colorResalte?: string; style?: React.CSSProperties;
}> = ({ texto, delay = 0, cada = 3, hueco = 28, resaltar = [], colorResalte = theme.colors.rosa, style }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return (
    <div style={{ display: "flex", flexWrap: "wrap", columnGap: hueco, rowGap: 8, ...style }}>
      {texto.split(" ").map((palabra, i) => {
        const p = spring({ frame: frame - delay - i * cada, fps, config: theme.spring.snappy });
        return (
          <span
            key={i}
            style={{
              display: "inline-block", opacity: p, transform: `translateY(${interpolate(p, [0, 1], [30, 0])}px)`,
              color: resaltar.includes(i) ? colorResalte : undefined,
            }}
          >
            {palabra}
          </span>
        );
      })}
    </div>
  );
};

/** Formatea un entero con espacio fino como separador de miles ("1 997"). */
export const miles = (n: number) => String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, " ");
