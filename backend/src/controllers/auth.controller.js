    import { config } from '../config/env.js';
import * as authService from '../services/auth.service.js';
import { formatUser, success, successMessage } from '../utils/response.js';

function getClientMeta(req) {
  return {
    ipAddress: req.ip || req.headers['x-forwarded-for'] || null,
    userAgent: req.headers['user-agent'] || null,
  };
}

export async function signup(req, res, next) {
  try {
    const {
      email,
      password,
      nombre,
      rol,
      primer_apellido,
      segundo_apellido,
      direccion,
      latitud,
      longitud,
      id_zona,
    } = req.body ?? {};

    const user = await authService.signup({
      email,
      password,
      nombre,
      rol,
      primerApellido: primer_apellido,
      segundoApellido: segundo_apellido,
      direccion,
      latitud,
      longitud,
      idZona: id_zona,
    });

    return success(
      res,
      { user: formatUser(user) },
      201
    );
  } catch (err) {
    next(err);
  }
}

export async function login(req, res, next) {
  try {
    const { email, password } = req.body;
    const meta = getClientMeta(req);
    const { user, accessToken, refreshToken } = await authService.login({
      email,
      password,
      ...meta,
    });

    return success(res, {
      user: formatUser(user),
      accessToken,
      refreshToken,
      expiresIn: config.jwt.accessExpiresSeconds,
    });
  } catch (err) {
    next(err);
  }
}

export async function refresh(req, res, next) {
  try {
    const { refreshToken } = req.body;
    const result = await authService.refreshAccessToken(refreshToken);
    return success(res, result);
  } catch (err) {
    next(err);
  }
}

export async function logout(req, res, next) {
  try {
    const { refreshToken } = req.body ?? {};
    await authService.logout(req.user.id, refreshToken);
    return successMessage(res, 'Logout exitoso. Sesión cerrada.');
  } catch (err) {
    next(err);
  }
}

export async function me(req, res, next) {
  try {
    const user = await authService.getCurrentUser(req.user.id);
    return success(res, formatUser(user));
  } catch (err) {
    next(err);
  }
}

export async function updateMe(req, res, next) {
  try {
    const user = await authService.updateCurrentUser(req.user.id, req.body);
    return success(res, formatUser(user));
  } catch (err) {
    next(err);
  }
}

export async function changePassword(req, res, next) {
  try {
    const { password_actual, password_nueva } = req.body;

    await authService.changeCurrentUserPassword(
      req.user.id,
      password_actual,
      password_nueva
    );

    return successMessage(res, 'Contraseña actualizada correctamente.');
  } catch (err) {
    next(err);
  }
}

export async function updateAvatar(req, res, next) {
  try {
    if (!req.file) {
      const err = new Error('Debes adjuntar una imagen en el campo "avatar".');
      err.code = 'PHOTO_REQUIRED';
      err.statusCode = 400;
      err.isValidation = true;
      throw err;
    }

    const user = await authService.updateAvatar(req.user.id, req.file);
    return success(res, { avatarUrl: user.avatar_url });
  } catch (err) {
    next(err);
  }
}

export async function deleteMe(req, res, next) {
  try {
    await authService.deleteAccount(req.user.id);
    return successMessage(res, 'Cuenta eliminada correctamente.');
  } catch (err) {
    next(err);
  }
}

export async function exportMyData(req, res, next) {
  try {
    const data = await authService.exportUserData(req.user.id);
    return success(res, data);
  } catch (err) {
    next(err);
  }
}
