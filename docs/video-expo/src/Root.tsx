import React, { useEffect, useState } from "react";
import { Composition, continueRender, delayRender, Sequence, staticFile } from "remotion";
import { ALTO, ANCHO, ESCENAS, FPS } from "./theme";
import { Gancho } from "./scenes/Gancho";
import { Presentacion } from "./scenes/Presentacion";
import { Sistema } from "./scenes/Sistema";
import { Construccion } from "./scenes/Construccion";
import { Resultados } from "./scenes/Resultados";
import { Cierre } from "./scenes/Cierre";

const DURACION = 1800;

/** Carga IBM Plex Sans (la misma del sistema) antes de dibujar el primer cuadro. */
const useFuentes = () => {
  const [espera] = useState(() => delayRender("fuentes"));
  useEffect(() => {
    const pesos: [string, string][] = [["400", "ibm-plex-sans-latin-400-normal.woff2"], ["600", "ibm-plex-sans-latin-600-normal.woff2"], ["700", "ibm-plex-sans-latin-700-normal.woff2"]];
    Promise.all(
      pesos.map(([peso, archivo]) =>
        new FontFace("IBM Plex Sans", `url(${staticFile("fonts/" + archivo)})`, { weight: peso }).load().then((f) => document.fonts.add(f)),
      ),
    ).then(() => continueRender(espera));
  }, [espera]);
};

export const VideoStand: React.FC = () => {
  useFuentes();
  const e = ESCENAS;
  return (
    <>
      <Sequence from={e.gancho.desde} durationInFrames={e.gancho.dur}><Gancho /></Sequence>
      <Sequence from={e.presentacion.desde} durationInFrames={e.presentacion.dur}><Presentacion /></Sequence>
      <Sequence from={e.sistema.desde} durationInFrames={e.sistema.dur}><Sistema /></Sequence>
      <Sequence from={e.construccion.desde} durationInFrames={e.construccion.dur}><Construccion /></Sequence>
      <Sequence from={e.resultados.desde} durationInFrames={e.resultados.dur}><Resultados /></Sequence>
      <Sequence from={e.cierre.desde} durationInFrames={e.cierre.dur}><Cierre /></Sequence>
    </>
  );
};

export const Root: React.FC = () => (
  <Composition id="VideoStand" component={VideoStand} durationInFrames={DURACION} fps={FPS} width={ANCHO} height={ALTO} />
);
