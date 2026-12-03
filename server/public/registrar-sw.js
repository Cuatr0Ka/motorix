/* Registra el service worker de Motorix (la política de seguridad del servidor no permite scripts dentro del HTML). */
if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('sw.js').catch((error) => {
      console.warn('No se pudo registrar el service worker de Motorix:', error);
    });
  });
}
