// theme.ts: única fuente de colores, curvas y resortes del video (paleta de Motorix, igual que el sistema y el cartel).
import { Easing } from "remotion";

export const theme = {
  colors: {
    vino: "#9B4F55", // color héroe
    vinoOscuro: "#6F3439",
    fondo: "#F5F2F1",
    tinta: "#2B2325",
    linea: "#DDD5D4",
    rosa: "#F4CFD2", // resalte sobre fondo vino
    blanco: "#FFFFFF",
    glow: "rgba(244, 207, 210, 0.45)",
  },
  fonts: {
    base: '"IBM Plex Sans", system-ui, sans-serif',
  },
  ease: {
    out: Easing.bezier(0.16, 1, 0.3, 1),
    inOut: Easing.bezier(0.83, 0, 0.17, 1),
    in: Easing.bezier(0.7, 0, 0.84, 0),
  },
  spring: {
    snappy: { damping: 14, stiffness: 160, mass: 0.6 },
    smooth: { damping: 20, stiffness: 90, mass: 1 },
    bouncy: { damping: 11, stiffness: 170, mass: 0.7 },
  },
} as const;

export const FPS = 30;
export const ANCHO = 1920;
export const ALTO = 1080;
// Inicio y duración (en cuadros) de cada escena; suman 1 800 cuadros = 60 s.
export const ESCENAS = {
  gancho: { desde: 0, dur: 150 },
  presentacion: { desde: 150, dur: 150 },
  sistema: { desde: 300, dur: 750 },
  construccion: { desde: 1050, dur: 300 },
  resultados: { desde: 1350, dur: 300 },
  cierre: { desde: 1650, dur: 150 },
} as const;
