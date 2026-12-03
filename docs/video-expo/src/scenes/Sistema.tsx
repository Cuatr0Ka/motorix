import React from "react";
import { AbsoluteFill, interpolate, Sequence, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { Entrance, SceneFrame, WordReveal } from "../components/Fx";
import { Captura, Cursor, MarcoNavegador, MarcoTelefono } from "../components/Pantalla";
import { theme } from "../theme";

/** Si existe `public/img/captura-celular.png` (captura real del teléfono), ponlo en true para mostrar el recuadro del celular. */
const TIENE_CAPTURA_CELULAR = true;

const ANCHO_MARCO = 1460;
const ALTO_CAPTURA = Math.round((ANCHO_MARCO / 3824) * 1928); // las capturas son de 3824×1928 (escala 2)
const TRASLAPE = 8;

type Toma = { desde: number; dur: number; archivo: string; zoomA: number; origen: string; sentido: 1 | -1; cursor: { desde: [number, number]; hasta: [number, number]; inicio: number } };

// Cuatro tomas del recorrido: panel, orden, cobro y reporte. Duran 7, 7, 6 y 5 s (10–35 s del video).
const TOMAS: Toma[] = [
  { desde: 0, dur: 210, archivo: "img/captura-panel.png", zoomA: 1.07, origen: "30% 30%", sentido: 1, cursor: { desde: [1180, 560], hasta: [300, 200], inicio: 50 } },
  { desde: 210, dur: 210, archivo: "img/captura-orden.png", zoomA: 1.07, origen: "40% 60%", sentido: -1, cursor: { desde: [1000, 250], hasta: [384, 640], inicio: 50 } },
  { desde: 420, dur: 180, archivo: "img/captura-pagos.png", zoomA: 1.03, origen: "50% 40%", sentido: 1, cursor: { desde: [600, 560], hasta: [1203, 249], inicio: 40 } },
  { desde: 600, dur: 150, archivo: "img/captura-tickets.png", zoomA: 1.03, origen: "50% 40%", sentido: 1, cursor: { desde: [600, 450], hasta: [1394, 245], inicio: 30 } },
];

const SUBTITULOS = [
  { desde: 0, dur: 210, texto: "Todo el taller en un panel" },
  { desde: 210, dur: 390, texto: "Orden, refacciones y cobro" },
  { desde: 600, dur: 150, texto: "Ticket y reporte en Excel" },
];

const Subtitulo: React.FC<{ texto: string; dur: number }> = ({ texto, dur }) => {
  const frame = useCurrentFrame();
  const sale = interpolate(frame, [dur - 6, dur], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <div style={{ position: "absolute", left: 0, right: 0, bottom: 52, display: "flex", justifyContent: "center", opacity: sale }}>
      <Entrance style={{ background: theme.colors.vino, color: theme.colors.blanco, borderRadius: 24, padding: "14px 54px", boxShadow: "0 24px 50px -16px rgba(111,52,57,0.7)" }}>
        <WordReveal texto={texto} cada={3} hueco={20} style={{ fontSize: 76, fontWeight: 600, letterSpacing: "-0.02em", justifyContent: "center", flexWrap: "nowrap" }} />
      </Entrance>
    </div>
  );
};

const FichaExcel: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - 50, fps, config: theme.spring.bouncy });
  const baja = interpolate(frame, [50, 80], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <div
      style={{
        position: "absolute", left: 300, bottom: 196, display: "flex", alignItems: "center", gap: 20, background: theme.colors.blanco, borderRadius: 24,
        padding: "16px 30px 16px 20px", border: `2px solid ${theme.colors.linea}`, boxShadow: "0 30px 60px -18px rgba(43,35,37,0.5)",
        opacity: Math.min(1, p), transform: `translateY(${interpolate(p, [0, 1], [60, 0])}px) scale(${interpolate(p, [0, 1], [0.8, 1])})`,
      }}
    >
      <div style={{ width: 70, height: 70, borderRadius: 16, background: "#1D7A46", color: "#fff", fontWeight: 700, fontSize: 46, display: "flex", alignItems: "center", justifyContent: "center" }}>X</div>
      <div>
        <div style={{ fontSize: 40, fontWeight: 600, color: theme.colors.tinta }}>ingresos.xlsx</div>
        <div style={{ marginTop: 8, height: 10, width: 260, borderRadius: 5, background: theme.colors.linea, overflow: "hidden" }}>
          <div style={{ width: `${baja * 100}%`, height: "100%", background: "#1D7A46" }} />
        </div>
      </div>
    </div>
  );
};

/** 10–35 s: recorrido del sistema en cuatro tomas con cursor y subtítulos. */
export const Sistema: React.FC = () => {
  const frame = useCurrentFrame();
  return (
    <SceneFrame tono="claro">
      <AbsoluteFill>
        <Entrance style={{ position: "absolute", left: 90, top: 22, fontSize: 62, fontWeight: 700, color: theme.colors.vino, letterSpacing: "-0.02em" }}>
          Así funciona
        </Entrance>
        <div style={{ position: "absolute", left: (1920 - ANCHO_MARCO) / 2, top: 112, transform: `translateY(${Math.sin(frame / 34) * 4}px)` }}>
          <MarcoNavegador ancho={ANCHO_MARCO}>
            <div style={{ position: "relative", width: ANCHO_MARCO, height: ALTO_CAPTURA }}>
              {TOMAS.map((t, i) => (
                <Sequence key={i} from={t.desde} durationInFrames={t.dur + (i < TOMAS.length - 1 ? TRASLAPE : 0)} layout="none">
                  <TomaVista toma={t} primera={i === 0} />
                </Sequence>
              ))}
            </div>
          </MarcoNavegador>
        </div>
        <Sequence from={600} layout="none">
          <FichaExcel />
          {TIENE_CAPTURA_CELULAR ? <Celular /> : null}
        </Sequence>
        {SUBTITULOS.map((s, i) => (
          <Sequence key={i} from={s.desde} durationInFrames={s.dur} layout="none">
            <Subtitulo texto={s.texto} dur={s.dur} />
          </Sequence>
        ))}
      </AbsoluteFill>
    </SceneFrame>
  );
};

const TomaVista: React.FC<{ toma: Toma; primera: boolean }> = ({ toma, primera }) => {
  const frame = useCurrentFrame();
  const entra = primera ? 1 : interpolate(frame, [0, TRASLAPE], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  return (
    <div style={{ position: "absolute", inset: 0, opacity: entra }}>
      <Captura archivo={toma.archivo} ancho={ANCHO_MARCO} alto={ALTO_CAPTURA} zoomA={toma.zoomA} origen={toma.origen} duracion={toma.dur} sentido={toma.sentido} />
      <Cursor desde={toma.cursor.desde} hasta={toma.cursor.hasta} inicio={toma.cursor.inicio} />
    </div>
  );
};

const Celular: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: frame - 12, fps, config: theme.spring.bouncy });
  return (
    <div style={{ position: "absolute", right: 120, top: 300, opacity: Math.min(1, p), transform: `translateY(${interpolate(p, [0, 1], [120, 0]) + Math.sin(frame / 28) * 5}px) rotate(${interpolate(p, [0, 1], [8, -3])}deg)` }}>
      <MarcoTelefono archivo="img/captura-celular.png" ancho={290} alto={590} />
    </div>
  );
};
