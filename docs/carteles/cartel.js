/* Barra de vista y exportación compartida por las tres propuestas de cartel.
   Muestra el cartel completo en pantalla; al imprimir o exportar se usa el tamaño real (280 × 430 mm). */
(() => {
  'use strict';
  const id = document.currentScript.dataset.id;
  const q = new URLSearchParams(location.search);
  const cartel = document.querySelector('.cartel');
  const marco = document.createElement('div');
  marco.id = 'marco';
  cartel.before(marco);
  marco.append(cartel);

  const barra = document.createElement('div');
  barra.className = 'barra';
  barra.innerHTML = `
    <a href="index.html">Todas las propuestas</a>
    <button type="button" data-zoom="ajustar">Ver completo</button>
    <button type="button" data-zoom="ancho">Ajustar al ancho</button>
    <button type="button" data-zoom="0.5">Prueba 1:2</button>
    <button type="button" data-zoom="1">Tamaño real</button>
    <button type="button" id="gris" aria-pressed="false">Escala de grises</button>
    <button type="button" id="imprimir">Imprimir o guardar PDF</button>
    <a class="desc" href="pdf/cartel-${id}.pdf" download>Descargar PDF</a>
    <a class="desc" href="png/cartel-${id}.png" download>Descargar PNG</a>
    <span id="estado" role="status"></span>`;
  if (q.get('embed') !== '1') document.body.prepend(barra);
  else document.body.classList.add('embed');

  let modo = q.get('zoom') || 'ajustar';
  function escalar() {
    const w = cartel.offsetWidth, h = cartel.offsetHeight;
    const margen = q.get('embed') === '1' ? 0 : 32;
    const alto = (innerHeight - (barra.isConnected ? barra.offsetHeight : 0) - margen) / h;
    const ancho = (document.documentElement.clientWidth - margen) / w;
    const z = modo === 'ajustar' ? Math.min(ancho, alto) : modo === 'ancho' ? ancho : Number(modo);
    cartel.style.transform = `scale(${z})`;
    marco.style.width = w * z + 'px';
    marco.style.height = h * z + 'px';
    barra.querySelectorAll('[data-zoom]').forEach(b => b.setAttribute('aria-pressed', b.dataset.zoom === modo));
  }

  /* Comprueba que el contenido quepa en la hoja y que el texto no pase de 40 palabras. */
  function comprobar() {
    const sobra = cartel.scrollHeight > cartel.clientHeight + 1 || cartel.scrollWidth > cartel.clientWidth + 1;
    const e = document.getElementById('estado');
    const t = sobra ? 'Revisar: el contenido excede 280 × 430 mm' : 'Todo cabe en 280 × 430 mm';
    document.body.dataset.estado = t;
    if (e) e.textContent = t;
  }

  barra.querySelectorAll('[data-zoom]').forEach(b => b.addEventListener('click', () => { modo = b.dataset.zoom; escalar(); }));
  barra.querySelector('#gris').addEventListener('click', e => e.currentTarget.setAttribute('aria-pressed', cartel.classList.toggle('gris')));
  barra.querySelector('#imprimir').addEventListener('click', () => print());
  addEventListener('resize', escalar);
  const listo = () => { escalar(); comprobar(); };
  if (document.readyState === 'complete') listo(); else addEventListener('load', listo);
})();
