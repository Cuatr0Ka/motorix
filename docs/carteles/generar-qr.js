/* Genera los dos códigos QR de los carteles con el diseño de Motorix (módulos redondeados, esquinas en vino y el
   logo al centro). Salen como SVG en docs/carteles/img/.

   Uso (desde esta carpeta, una sola vez: npm i qrcode):
     node generar-qr.js <URL de "Prueba el sistema"> <URL de "Conoce el proyecto">
   Si no se pasan URL, se usan las de producción de Motorix y el reporte público de Notion. */
const QR = require('qrcode');
const fs = require('fs');
const path = require('path');

const VINO = '#9B4F55';
const TINTA = '#2B2325';
const LINEA = '#DDD5D4';
const img = path.join(__dirname, 'img');

const urlSistema = process.argv[2] || 'https://motorix-58i3.onrender.com/instalar.html';
const urlProyecto = process.argv[3] || 'https://veil-behavior-c43.notion.site/Reporte-final-y-seguimiento-continuo-de-proyecto-IA-0441eb9b982d83f8934e013e6eb2a665';

// El logo va dentro del QR: se incrusta en base64 porque un SVG usado como <img> no carga archivos externos.
const logo = fs.readFileSync(path.join(__dirname, '..', '..', 'client', 'web', 'icons', 'Icon-192.png')).toString('base64');

function disenar(texto) {
  // Corrección de errores alta (30 %): permite tapar el centro con el logo y seguir leyéndose.
  const qr = QR.create(texto, { errorCorrectionLevel: 'H' });
  const n = qr.modules.size;
  const datos = qr.modules.data;
  const borde = 3; // margen blanco, en módulos
  const total = n + borde * 2;
  const oscuro = (x, y) => x >= 0 && y >= 0 && x < n && y < n && datos[y * n + x] === 1;

  // Zona libre del centro para el logo: ~21 % del lado, siempre en un número impar de módulos.
  const hueco = Math.max(5, Math.round(n * 0.21) | 1);
  const c0 = Math.floor((n - hueco) / 2);
  const enLogo = (x, y) => x >= c0 - 1 && x < c0 + hueco + 1 && y >= c0 - 1 && y < c0 + hueco + 1;
  const enEsquina = (x, y) => (x < 8 && y < 8) || (x >= n - 8 && y < 8) || (x < 8 && y >= n - 8);

  let puntos = '';
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) {
      if (!oscuro(x, y) || enLogo(x, y) || enEsquina(x, y)) continue;
      puntos += `<rect x="${x + borde + 0.06}" y="${y + borde + 0.06}" width="0.88" height="0.88" rx="0.32"/>`;
    }
  }

  // Esquinas de posición: anillo vino y centro vino, con las puntas redondeadas.
  const esquina = (ox, oy) => {
    const x = ox + borde, y = oy + borde;
    return `<rect x="${x + 0.5}" y="${y + 0.5}" width="6" height="6" rx="1.9" fill="none" stroke="${VINO}" stroke-width="1"/>` +
           `<rect x="${x + 2}" y="${y + 2}" width="3" height="3" rx="1" fill="${VINO}"/>`;
  };

  const centro = total / 2;
  const lado = hueco + 0.4;
  const logoSvg =
    `<rect x="${centro - lado / 2}" y="${centro - lado / 2}" width="${lado}" height="${lado}" rx="${lado * 0.28}" fill="#fff" stroke="${LINEA}" stroke-width="0.12"/>` +
    `<image x="${centro - lado * 0.38}" y="${centro - lado * 0.38}" width="${lado * 0.76}" height="${lado * 0.76}" href="data:image/png;base64,${logo}"/>`;

  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${total} ${total}" shape-rendering="geometricPrecision" role="img" aria-label="Código QR de ${texto}">` +
    `<rect x="0.15" y="0.15" width="${total - 0.3}" height="${total - 0.3}" rx="2.2" fill="#fff" stroke="${VINO}" stroke-width="0.3"/>` +
    `<g fill="${TINTA}">${puntos}</g>` +
    esquina(0, 0) + esquina(n - 7, 0) + esquina(0, n - 7) +
    logoSvg + `</svg>`;
}

fs.writeFileSync(path.join(img, 'qr-sistema.svg'), disenar(urlSistema));
fs.writeFileSync(path.join(img, 'qr-proyecto.svg'), disenar(urlProyecto));
console.log('QR generados:\n  sistema  →', urlSistema, '\n  proyecto →', urlProyecto);
