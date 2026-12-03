import React from "react";
import { AbsoluteFill, Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { Entrance, SceneFrame, WordReveal } from "../components/Fx";
import { theme } from "../theme";

const INTEGRANTES = [
  "Carlos Castro Rafael",
  "Raúl Francisco Amador",
  "Edward Negrete Bustos",
  "Ignacio Joaquín Trejo",
  "José Adrián Mendoza Hernández",
  "Jorge Francisco Domínguez Ramírez",
];

/** 55–60 s: invitación a probar el sistema, con el QR y los nombres del equipo. */
export const Cierre: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - 10, fps, config: theme.spring.bouncy });
  const pulso = 1 + Math.sin(frame / 12) * 0.018;
  const brillo = 60 + Math.sin(frame / 12) * 24;
  return (
    <SceneFrame tono="vino">
      <AbsoluteFill style={{ flexDirection: "row", alignItems: "center", justifyContent: "center", gap: 110 }}>
        <div style={{ width: 880 }}>
          <WordReveal texto="Pruébalo aquí" delay={4} cada={6} hueco={34} resaltar={[1]} style={{ fontSize: 190, fontWeight: 700, color: theme.colors.blanco, letterSpacing: "-0.03em", lineHeight: 1.02 }} />
          <div style={{ marginTop: 34, display: "flex", flexDirection: "column", gap: 6 }}>
            {INTEGRANTES.map((nombre, i) => (
              <Entrance key={nombre} delay={22 + i * 4} style={{ fontSize: 44, fontWeight: 600, color: theme.colors.blanco, lineHeight: 1.2 }}>{nombre}</Entrance>
            ))}
          </div>
          <Entrance delay={50} style={{ marginTop: 24, fontSize: 52, fontWeight: 400, color: theme.colors.rosa }}>ISC · SCG-1009 · ITSH</Entrance>
        </div>
        <div style={{ opacity: Math.min(1, p), transform: `scale(${interpolate(p, [0, 1], [0.6, 1]) * pulso})`, filter: `drop-shadow(0 0 ${brillo}px ${theme.colors.glow})` }}>
          <Img src={staticFile("img/qr-sistema.svg")} style={{ width: 600, height: 600, display: "block" }} />
        </div>
      </AbsoluteFill>
    </SceneFrame>
  );
};
