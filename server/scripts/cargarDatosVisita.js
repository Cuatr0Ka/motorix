/**
 * Prepara lo que usan las personas que prueban la app desde el QR del cartel (botón «Probar sin cuenta»):
 *  - dos usuarios de visita: `visita-recepcion` (RECEPTIONIST) y `visita-mecanico` (MECHANIC), con una contraseña aleatoria
 *    que nadie conoce (solo se entra con el botón de prueba, nunca tecleando una contraseña);
 *  - 10 vehículos `PRUEBA-01` a `PRUEBA-10` con su cliente y una orden EN_REPARACION asignada a `visita-mecanico`;
 *  - la refacción «Balatas de prueba» (`PRB-BAL`), para no gastar el inventario de la demo en vivo (EXPO-xx).
 *
 * Es ADITIVO y repetible: borra solo lo de visita anterior (placas PRUEBA-xx) y lo vuelve a crear. No toca los datos EXPO.
 * Úsalo antes de cada jornada para devolver las órdenes de prueba a su estado inicial.
 *
 * Uso (desde server/):  node --env-file=../.env.tidb scripts/cargarDatosVisita.js            -> solo muestra el resumen
 *                       node --env-file=../.env.tidb scripts/cargarDatosVisita.js --confirmar -> crea o restablece
 */
import crypto from 'node:crypto';
import bcrypt from 'bcryptjs';
import { withTransaction, query } from '../config/db.js';
import { VISITOR_USERS } from '../services/demoService.js';

const CONFIRMAR = process.argv.includes('--confirmar');
const TOTAL = 10;
const pad = (n) => String(n).padStart(2, '0');
const now = () => {
  const d = new Date();
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
};

const OWNERS = ['Visita Uno', 'Visita Dos', 'Visita Tres', 'Visita Cuatro', 'Visita Cinco', 'Visita Seis', 'Visita Siete', 'Visita Ocho', 'Visita Nueve', 'Visita Diez'];
const CARS = [['Nissan', 'Versa', 2019, 'Gris'], ['Chevrolet', 'Aveo', 2017, 'Blanco'], ['Volkswagen', 'Jetta', 2020, 'Negro'], ['Toyota', 'Yaris', 2018, 'Plata'],
  ['Honda', 'Fit', 2016, 'Rojo'], ['Ford', 'Fiesta', 2015, 'Azul'], ['Mazda', 'Mazda 2', 2019, 'Gris'], ['Kia', 'Forte', 2020, 'Blanco'],
  ['Hyundai', 'Accent', 2017, 'Negro'], ['Suzuki', 'Swift', 2021, 'Rojo']];
const MARK = '@visita.motorix';

async function main() {
  console.log(`Se prepararán 2 usuarios de visita, ${TOTAL} vehículos PRUEBA-xx con su orden en reparación y la refacción PRB-BAL.`);
  if (!CONFIRMAR) {
    console.log('No se cambió nada. Para aplicarlo: node --env-file=../.env.tidb scripts/cargarDatosVisita.js --confirmar');
    return;
  }
  const stamp = now();
  await withTransaction(async (c) => {
    const run = async (sql, params = []) => (await c.execute(sql, params))[0];

    // 1. Usuarios de visita (se crean una vez; la contraseña es aleatoria y se descarta)
    const ids = {};
    for (const u of VISITOR_USERS) {
      const [found] = await run('SELECT id FROM users WHERE username = ?', [u.username]);
      if (found) {
        ids[u.role] = found.id;
        await run('UPDATE users SET active = 1, role = ? WHERE id = ?', [u.role, found.id]);
      } else {
        const hash = await bcrypt.hash(crypto.randomBytes(24).toString('hex'), 10);
        const result = await run('INSERT INTO users (username, name, email, password_hash, role) VALUES (?, ?, ?, ?, ?)', [u.username, u.name, u.email, hash, u.role]);
        ids[u.role] = result.insertId;
      }
    }
    const reception = ids.RECEPTIONIST;
    const mechanic = ids.MECHANIC;

    // 2. Borrar lo de visita anterior (placas PRUEBA-xx y sus clientes)
    const oldVehicles = (await run("SELECT id, client_id FROM vehicles WHERE license_plate LIKE 'PRUEBA-%'")).map((v) => v);
    if (oldVehicles.length > 0) {
      const vIds = oldVehicles.map((v) => v.id);
      const cIds = oldVehicles.map((v) => v.client_id);
      const inV = vIds.map(() => '?').join(',');
      const inC = cIds.map(() => '?').join(',');
      const orderIds = (await run(`SELECT id FROM service_orders WHERE vehicle_id IN (${inV})`, vIds)).map((o) => o.id);
      if (orderIds.length > 0) {
        const inO = orderIds.map(() => '?').join(',');
        for (const table of ['tickets', 'payments', 'inventory_movements', 'order_parts', 'order_labor', 'order_services', 'order_status_history']) {
          await run(`DELETE FROM ${table} WHERE order_id IN (${inO})`, orderIds);
        }
        await run(`DELETE FROM maintenance WHERE order_id IN (${inO})`, orderIds);
        await run(`DELETE FROM service_orders WHERE id IN (${inO})`, orderIds);
      }
      await run(`DELETE FROM maintenance WHERE vehicle_id IN (${inV})`, vIds);
      await run(`DELETE FROM appointments WHERE vehicle_id IN (${inV})`, vIds);
      await run(`DELETE FROM client_notices WHERE client_id IN (${inC})`, cIds);
      await run(`DELETE FROM vehicles WHERE id IN (${inV})`, vIds);
      await run(`DELETE FROM clients WHERE id IN (${inC})`, cIds);
    }

    // 3. Refacción propia de visita
    await run("DELETE FROM inventory_movements WHERE part_id IN (SELECT id FROM parts WHERE code = 'PRB-BAL')");
    await run("DELETE FROM parts WHERE code = 'PRB-BAL'");
    await run(
      `INSERT INTO parts (code, name, category, brand, unit, stock, min_stock, purchase_price, sale_price, created_at, updated_at)
       VALUES ('PRB-BAL', 'Balatas de prueba', 'Frenos', 'Brembo', 'juego', 200, 5, 520, 820, ?, ?)`,
      [stamp, stamp],
    );

    // 4. Clientes, vehículos y una orden en reparación por vehículo
    for (let i = 0; i < TOTAL; i += 1) {
      const n = pad(i + 1);
      const client = await run(
        'INSERT INTO clients (name, phone, email, address, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
        [OWNERS[i], `77600000${n}`, `visita${n}${MARK}`, 'Dirección de ejemplo, Huauchinango, Puebla', stamp, stamp],
      );
      const [brand, model, year, color] = CARS[i];
      const mileage = 40000 + i * 7300;
      const vehicle = await run(
        'INSERT INTO vehicles (client_id, brand, model, year, license_plate, color, current_mileage, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [client.insertId, brand, model, year, `PRUEBA-${n}`, color, mileage, stamp, stamp],
      );
      const order = await run(
        `INSERT INTO service_orders (client_id, vehicle_id, mechanic_id, status, reported_problem, entry_mileage, diagnosis, observations, created_by, created_at, updated_at)
         VALUES (?, ?, ?, 'EN_REPARACION', 'Ruido al frenar', ?, 'Revisión inicial: ruido al frenar.', 'Orden de prueba para visitantes', ?, ?, ?)`,
        [client.insertId, vehicle.insertId, mechanic, mileage, reception, stamp, stamp],
      );
      for (const [from, to, by] of [[null, 'RECIBIDO', reception], ['RECIBIDO', 'DIAGNOSTICO', mechanic], ['DIAGNOSTICO', 'EN_REPARACION', mechanic]]) {
        await run('INSERT INTO order_status_history (order_id, from_status, to_status, changed_by, changed_at) VALUES (?, ?, ?, ?, ?)', [order.insertId, from, to, by, stamp]);
      }
      await run('INSERT INTO order_services (order_id, service_type_id, description, amount, created_at, updated_at) VALUES (?, NULL, ?, ?, ?, ?)', [order.insertId, 'Cambio de balatas delanteras', 850, stamp, stamp]);
      await run('INSERT INTO order_labor (order_id, description, amount, created_at, updated_at) VALUES (?, ?, ?, ?, ?)', [order.insertId, 'Mano de obra frenos', 400, stamp, stamp]);
    }
  });
  const [{ total }] = await query("SELECT COUNT(*) AS total FROM service_orders o JOIN vehicles v ON v.id = o.vehicle_id WHERE v.license_plate LIKE 'PRUEBA-%'");
  console.log(`Listo: ${total} órdenes de prueba en reparación y usuarios de visita preparados.`);
}

main().then(() => process.exit(0)).catch((error) => {
  console.error('Falló la carga:', error.message);
  process.exit(1);
});
