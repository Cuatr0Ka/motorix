/* Página de instalación de Motorix: muestra el botón "Instalar app" cuando el navegador lo permite
   y las instrucciones manuales para el resto de los casos (la política de seguridad no admite scripts en el HTML). */
(() => {
  const boton = document.getElementById('instalar');
  const instalada = document.getElementById('instalada');
  const android = document.getElementById('android');
  const iphone = document.getElementById('iphone');

  const yaInstalada = window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
  const esIphone = /iphone|ipad|ipod/i.test(navigator.userAgent);

  // Cada quien ve primero las instrucciones de su dispositivo.
  if (esIphone) {
    android.hidden = true;
  } else if (/android/i.test(navigator.userAgent)) {
    iphone.hidden = true;
  }

  if (yaInstalada) {
    instalada.hidden = false;
    android.hidden = true;
    iphone.hidden = true;
    return;
  }

  let aviso = null;
  window.addEventListener('beforeinstallprompt', (evento) => {
    evento.preventDefault();
    aviso = evento;
    boton.hidden = false;
  });

  boton.addEventListener('click', async () => {
    if (!aviso) return;
    aviso.prompt();
    const { outcome } = await aviso.userChoice;
    aviso = null;
    if (outcome === 'accepted') boton.hidden = true;
  });

  window.addEventListener('appinstalled', () => {
    boton.hidden = true;
    instalada.hidden = false;
  });
})();
