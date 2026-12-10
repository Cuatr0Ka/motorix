import * as userModel from '../models/userModel.js';
import { AppError } from '../utils/AppError.js';
import { signToken } from '../utils/jwt.js';
import { getJwtConfig } from '../config/env.js';
import { toPublicUser } from './authService.js';

/** Usuarios de visita: solo se entra a ellos con el botón «Probar sin cuenta» (su contraseña es aleatoria y desconocida). */
export const VISITOR_USERS = Object.freeze([
  { role: 'RECEPTIONIST', username: 'visita-recepcion', name: 'Visita (recepción)', email: 'visita.recepcion@visita.motorix' },
  { role: 'MECHANIC', username: 'visita-mecanico', name: 'Visita (mecánico)', email: 'visita.mecanico@visita.motorix' },
]);

export const isVisitorUsername = (username) => VISITOR_USERS.some((u) => u.username === username);

/** El acceso de visita solo existe si se activa con `DEMO_ENABLED=true`. */
export const isDemoEnabled = (source = process.env) => String(source.DEMO_ENABLED ?? '').toLowerCase() === 'true';

/** Entrega una sesión del usuario de visita del rol pedido, sin contraseña. */
export async function startDemoSession(role, source = process.env) {
  if (!isDemoEnabled(source)) throw AppError.notFound();
  const visitor = VISITOR_USERS.find((u) => u.role === role);
  if (!visitor) throw AppError.validation('Elige recepción o mecánico.');
  const record = await userModel.findByIdentifier(visitor.username);
  if (!record || !record.user.active) {
    throw AppError.unprocessable('DEMO_NOT_READY', 'La demostración no está preparada. Avisa al equipo del taller.');
  }
  await userModel.touchActivity(record.user.id, 0, { force: true });
  return { token: signToken(record.user.id), expiresIn: getJwtConfig().jwtExpiresInSeconds, user: toPublicUser(record.user) };
}
