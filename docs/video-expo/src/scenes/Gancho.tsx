import React from "react";
import { AbsoluteFill, useCurrentFrame } from "remotion";
import { SceneFrame, WordReveal } from "../components/Fx";
import { theme } from "../theme";

/** 0–5 s: la pregunta aparece palabra por palabra sobre fondo vino. */
export const Gancho: React.FC = () => {
  const frame = useCurrentFrame();
  const respira = 1 + Math.sin(frame / 22) * 0.012;
  return (
    <SceneFrame tono="vino">
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", padding: "0 140px", transform: `scale(${respira})` }}>
        <WordReveal
          texto="¿Dónde quedó el historial de ese auto?"
          delay={4}
          cada={6}
          hueco={34}
          resaltar={[6]}
          style={{ justifyContent: "center", textAlign: "center", fontSize: 168, fontWeight: 700, lineHeight: 1.06, letterSpacing: "-0.03em", color: theme.colors.blanco }}
        />
      </AbsoluteFill>
    </SceneFrame>
  );
};
