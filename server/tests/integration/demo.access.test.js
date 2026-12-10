import request from 'supertest';
import bcrypt from 'bcryptjs';
import { afterEach, beforeEach, describe, expect, it } from '@jest/globals';
import { createApp } from '../../app.js';
import { query } from '../../config/db.js';
import { auth, resetDatabase } from '../helpers/factories.js';
import { VISITOR_USERS } from '../../services/demoService.js';

const app = createApp();

async function crearVisitas() {
  const hash = await bcrypt.hash('Aleatoria-2026-xyz', 4);
  for (const u of VISITOR_USERS) {
    await query('INSERT INTO users (username, name, email, password_hash, role) VALUES (?, ?, ?, ?, ?)', [u.username, u.name, u.email, hash, u.role]);
  }
}

beforeEach(async () => {
  await resetDatabase();
});
afterEach(() => {
  delete process.env.DEMO_ENABLED;
});

describe('acceso de visita (botón «Probar sin cuenta»)', () => {
  it('test_sin_demo_enabled_el_acceso_de_visita_no_existe', async () => {
    await crearVisitas();

    const res = await request(app).post('/api/auth/demo').send({ role: 'RECEPTIONIST' });

    expect(res.status).toBe(404);
  });

  it('test_con_demo_enabled_entrega_sesion_del_usuario_de_visita_de_cada_rol', async () => {
    process.env.DEMO_ENABLED = 'true';
    await crearVisitas();

    const recepcion = await request(app).post('/api/auth/demo').send({ role: 'RECEPTIONIST' });
    const mecanico = await request(app).post('/api/auth/demo').send({ role: 'MECHANIC' });

    expect(recepcion.status).toBe(200);
    expect(recepcion.body.data.user.username).toBe('visita-recepcion');
    expect(recepcion.body.data.user.role).toBe('RECEPTIONIST');
    expect(mecanico.body.data.user.username).toBe('visita-mecanico');
    const yo = await request(app).get('/api/auth/me').set(auth(mecanico.body.data.token));
    expect(yo.status).toBe(200);
    expect(yo.body.data.role).toBe('MECHANIC');
  });

  it('test_no_permite_pedir_el_rol_administrador', async () => {
    process.env.DEMO_ENABLED = 'true';
    await crearVisitas();

    const res = await request(app).post('/api/auth/demo').send({ role: 'ADMIN' });

    expect(res.status).toBe(400);
  });

  it('test_si_los_usuarios_de_visita_no_existen_responde_que_no_esta_preparada', async () => {
    process.env.DEMO_ENABLED = 'true';

    const res = await request(app).post('/api/auth/demo').send({ role: 'MECHANIC' });

    expect(res.status).toBe(422);
    expect(res.body.error.code).toBe('DEMO_NOT_READY');
  });

  it('test_un_usuario_de_visita_no_puede_cambiar_su_contrasena', async () => {
    process.env.DEMO_ENABLED = 'true';
    await crearVisitas();
    const sesion = await request(app).post('/api/auth/demo').send({ role: 'RECEPTIONIST' });

    const res = await request(app)
      .post('/api/auth/change-password')
      .set(auth(sesion.body.data.token))
      .send({ currentPassword: 'Aleatoria-2026-xyz', newPassword: 'Nueva-Clave-2026' });

    expect(res.status).toBe(403);
  });
});
