import React from "react";
import { AbsoluteFill, Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { Entrance, SceneFrame, WordReveal } from "../components/Fx";
import { theme } from "../theme";

/** 5–10 s: el logo entra con un resorte y gira; debajo, el nombre y la promesa. */
export const Presentacion: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const entra = spring({ frame, fps, config: theme.spring.bouncy });
  const gira = interpolate(spring({ frame, fps, config: theme.spring.smooth }), [0, 1], [-120, 0]);
  const flota = Math.sin(frame / 30) * 6;
  return (
    <SceneFrame tono="vino">
      <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", gap: 36 }}>
        <div style={{ height: 380, display: "flex", alignItems: "center", transform: `translateY(${flota}px)` }}>
          <Img
            src={staticFile("img/logo-motorix.png")}
            style={{
              width: 360, height: 360, opacity: Math.min(1, entra), transform: `scale(${interpolate(entra, [0, 1], [0.4, 1])}) rotate(${gira}deg)`,
              filter: `brightness(0) invert(1) drop-shadow(0 0 40px ${theme.colors.glow})`,
            }}
          />
        </div>
        <Entrance delay={14} style={{ fontSize: 210, fontWeight: 700, color: theme.colors.blanco, letterSpacing: "-0.03em", lineHeight: 1 }}>
          Motorix
        </Entrance>
        <WordReveal
          texto="tu taller bajo control"
          delay={26}
          cada={5}
          hueco={26}
          resaltar={[2, 3]}
          style={{ justifyContent: "center", fontSize: 96, fontWeight: 600, color: theme.colors.blanco, letterSpacing: "-0.02em" }}
        />
      </AbsoluteFill>
    </SceneFrame>
  );
};
