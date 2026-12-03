# Guion de los videos por rol

Tres videos cortos que muestran cómo usa Motorix cada rol. Ninguno debe pasar de 40 segundos: cada guion está pensado
para durar unos 35 s (el de recepción, 38 s) y tiene entre 70 y 85 palabras de narración, a un ritmo de unas 2.3
palabras por segundo.

Los nombres de los botones de los detalles de orden y de cobro están tomados del código, no de la pantalla: conviene
hacer un ensayo antes de grabar.

## Antes de grabar

- Usa una ventana de Chrome a pantalla completa, con zoom al 100 %, sin otras pestañas ni notificaciones.
- Mueve el mouse despacio y detente 1 s en lo que deba leerse.
- Abre una ventana por rol y deja la sesión iniciada antes de grabar. No muestres las contraseñas en pantalla.
- Recarga con Ctrl+F5 para tener la versión más reciente. Deja el menú lateral pequeño (solo íconos).
- Graba primero la pantalla y agrega la voz después, para no apurarte con los segundos.
- Los usuarios de ejemplo son `admin`, `recepcion` y `mecanico`. El sitio publicado es
  https://motorix-58i3.onrender.com (Render gratis se duerme a los 15 min: la primera carga tarda unos 50 s).

---

## Video 1: Administrador (~35 s)

Usuario: `admin`. Empieza en **Inicio**.

| Tiempo | Qué se ve y cómo moverse | Narración |
|---|---|---|
| 0–5 s | **Inicio.** Deja el cursor sobre el saludo y baja un poco hasta el aviso de stock. | "El administrador entra y ve de inmediato el resumen del taller." |
| 5–15 s | **Panel de control.** Pasa el mouse despacio por las 4 tarjetas de arriba, luego por la gráfica de ingresos por mes y baja a «Resumen operativo». | "En el panel de control ve vehículos en reparación, citas próximas, mantenimientos vencidos y refacciones con stock bajo, además de los ingresos por mes y por método de pago." |
| 15–21 s | **Inventario.** Muestra la tabla y señala las filas con estado «Bajo» y la agotada. | "En inventario detecta qué refacciones hay que reponer." |
| 21–29 s | **Menú de la cuenta (arriba a la derecha) → Reportes.** Deja visible «Este mes» y la gráfica de ingresos por día. Señala «Exportar Excel» sin hacer clic. | "Desde el menú de su cuenta consulta los reportes de ingresos y los exporta a Excel." |
| 29–35 s | **Menú de la cuenta → Usuarios** y después **Bitácora**, unos 3 s en cada una. | "También administra los usuarios y revisa la bitácora de acciones sensibles." |

---

## Video 2: Recepción (~38 s)

Usuario: `recepcion`. Empieza en **Inicio**.

> Este video **cobra una orden y genera un ticket de verdad**. Si no quieres modificar los datos publicados, grábalo
> en una copia local con MySQL.

| Tiempo | Qué se ve y cómo moverse | Narración |
|---|---|---|
| 0–5 s | **Inicio.** Se ven los accesos rápidos: Citas, Órdenes, Clientes y Pagos. | "Recepción atiende al cliente desde el primer momento." |
| 5–13 s | **Citas.** Muestra la lista y abre el detalle de una cita con el ícono del ojo. | "Programa y consulta las citas de llegada de los vehículos." |
| 13–25 s | **Órdenes.** Abre **OS-000035** (Jorge Luna, estado Terminado). Baja hasta la sección de cobro y pulsa **Cobrar**. Elige Efectivo y confirma. | "Cuando el trabajo termina, abre la orden y registra el cobro con el método que elija el cliente." |
| 25–32 s | En la misma orden pulsa **Generar ticket**. Luego entra a **Tickets** y muestra la fila nueva. | "El sistema genera el ticket, listo para imprimir." |
| 32–38 s | **Clientes por avisar.** Muestra la lista y marca **Avisado** en el primero. | "Y le recuerda a quién avisar: vehículo listo, citas y mantenimientos." |

---

## Video 3: Mecánico (~35 s)

Usuario: `mecanico`. Empieza en **Inicio**. El menú solo trae Inicio, Clientes, Vehículos y **Mis órdenes**.

| Tiempo | Qué se ve y cómo moverse | Narración |
|---|---|---|
| 0–6 s | **Inicio.** Mueve el cursor por el menú lateral para que se vea que solo tiene lo necesario. | "El mecánico ve solo lo que necesita para trabajar." |
| 6–14 s | **Mis órdenes.** Muestra la lista de sus órdenes asignadas y abre **OS-000036** (José Antonio Ramírez, en Diagnóstico). | "En Mis órdenes ve únicamente las que le asignaron." |
| 14–26 s | Dentro de la orden, cambia el estado a **En reparación**. Luego pulsa **Agregar refacción**, elige una y guarda. | "Actualiza el estado de la reparación y registra las refacciones que usa, y el inventario se descuenta solo." |
| 26–35 s | **Vehículos.** Abre un vehículo y muestra su historial de servicios. | "Y consulta el historial del vehículo antes de empezar." |

Si el estado indicado no está disponible en esa orden, usa otra de la lista. Antes de grabar, confirma en
**Inventario** que el stock baja al agregar la refacción, para que la frase «se descuenta solo» sea cierta.
