import { Router } from 'express';
import * as authController from '../controllers/auth.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';
import { handleAvatarUploadError, uploadAvatar } from '../middleware/avatar.middleware.js';
import { authLimiter } from '../middleware/rateLimiter.js';

const router = Router();

router.post('/signup', authLimiter, authController.signup);
router.post('/login', authLimiter, authController.login);
router.post('/refresh', authLimiter, authController.refresh);
router.post('/logout', authenticate, authController.logout);
router.get('/me', authenticate, authController.me);

router.patch('/me', authenticate, authController.updateMe);

router.patch('/me/password', authenticate, authController.changePassword);

router.post('/me/avatar', authenticate, (req, res, next) => {
  uploadAvatar(req, res, (err) => {
    if (err) return handleAvatarUploadError(err, req, res, next);
    return next();
  });
}, authController.updateAvatar);

router.delete('/me', authenticate, authController.deleteMe);
router.get('/me/export', authenticate, authController.exportMyData);

export default router;

