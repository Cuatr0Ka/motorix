import React from "react";
import { Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { theme } from "../theme";

const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

/** Captura dentro de un marco de navegador, con zoom lento (Ken Burns) y recorte opcional. */
export const Captura: React.FC<{
  archivo: string; ancho: number; alto: number; zoomA?: number; origen?: string; duracion: number; sentido?: 1 | -1;
}> = ({ archivo, ancho, alto, zoomA = 1.08, origen = "50% 50%", duracion, sentido = 1 }) => {
  const frame = useCurrentFrame();
  const t = interpolate(frame, [0, duracion], sentido === 1 ? [1, zoomA] : [zoomA, 1], { easing: theme.ease.inOut, ...clamp });
  return (
    <div style={{ width: ancho, height: alto, overflow: "hidden", position: "relative" }}>
      <Img
        src={staticFile(archivo)}
        style={{ width: "100%", height: "100%", objectFit: "cover", objectPosition: "left top", transform: `scale(${t})`, transformOrigin: origen }}
      />
    </div>
  );
};

/** Marco de navegador con barra superior y sombra. */
export const MarcoNavegador: React.FC<{ ancho: number; children: React.ReactNode; direccion?: string }> = ({ ancho, children, direccion = "motorix-58i3.onrender.com" }) => (
  <div style={{ width: ancho, borderRadius: 28, overflow: "hidden", background: theme.colors.blanco, border: `1px solid ${theme.colors.linea}`, boxShadow: "0 40px 80px -20px rgba(43,35,37,0.45)" }}>
    <div style={{ height: 52, background: "#ECE6E4", display: "flex", alignItems: "center", gap: 10, padding: "0 20px" }}>
      {["#E08A8A", "#E6C47A", "#8FC79A"].map((c) => (
        <div key={c} style={{ width: 16, height: 16, borderRadius: 8, background: c }} />
      ))}
      <div style={{ marginLeft: 18, flex: 1, height: 30, borderRadius: 15, background: theme.colors.blanco, color: "#6B5D60", fontSize: 20, display: "flex", alignItems: "center", padding: "0 16px" }}>
        {direccion}
      </div>
    </div>
    {children}
  </div>
);

/** Cursor que viaja de un punto a otro y "hace clic" con una onda al llegar. */
export const Cursor: React.FC<{ desde: [number, number]; hasta: [number, number]; inicio: number; viaje?: number }> = ({ desde, hasta, inicio, viaje = 28 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = interpolate(frame, [inicio, inicio + viaje], [0, 1], { easing: theme.ease.inOut, ...clamp });
  const x = interpolate(p, [0, 1], [desde[0], hasta[0]]);
  const y = interpolate(p, [0, 1], [desde[1], hasta[1]]);
  const visible = interpolate(frame, [inicio - 6, inicio, inicio + viaje + 40, inicio + viaje + 50], [0, 1, 1, 0], clamp);
  const clic = spring({ frame: frame - (inicio + viaje), fps, config: { damping: 30, stiffness: 120 } });
  const baja = frame >= inicio + viaje && frame < inicio + viaje + 6 ? 0.9 : 1;
  return (
    <>
      <div
        style={{
          position: "absolute", left: x - 40, top: y - 40, width: 80, height: 80, borderRadius: 40, border: `5px solid ${theme.colors.vino}`,
          opacity: frame >= inicio + viaje ? (1 - clic) * 0.9 : 0, transform: `scale(${0.4 + clic * 1.4})`,
        }}
      />
      <svg width="64" height="64" viewBox="0 0 24 24" style={{ position: "absolute", left: x - 6, top: y - 4, opacity: visible, transform: `scale(${baja})`, filter: "drop-shadow(0 6px 8px rgba(0,0,0,0.35))" }}>
        <path d="M5 3l14 8-6 1.5L10.5 19z" fill={theme.colors.tinta} stroke="#fff" strokeWidth="1.4" strokeLinejoin="round" />
      </svg>
    </>
  );
};

/** Marco de teléfono con una captura recortada dentro. */
export const MarcoTelefono: React.FC<{ archivo: string; ancho: number; alto: number }> = ({ archivo, ancho, alto }) => (
  <div style={{ width: ancho, height: alto, borderRadius: 44, background: theme.colors.tinta, padding: 12, boxShadow: "0 40px 70px -15px rgba(43,35,37,0.6)" }}>
    <div style={{ width: "100%", height: "100%", borderRadius: 34, overflow: "hidden", background: theme.colors.fondo, position: "relative" }}>
      <Img src={staticFile(archivo)} style={{ width: "100%", height: "100%", objectFit: "cover", objectPosition: "top" }} />
    </div>
  </div>
);
