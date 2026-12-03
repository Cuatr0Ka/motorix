{{flutter_js}}
{{flutter_build_config}}

// Sin "serviceWorkerSettings": el service worker de Flutter está obsoleto (se da de baja solo).
// Motorix usa el suyo, sw.js, que se registra desde registrar-sw.js.
_flutter.loader.load();
