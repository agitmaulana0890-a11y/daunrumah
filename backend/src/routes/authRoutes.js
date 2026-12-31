import { Router } from 'express';
import { syncUser, updateFcmToken, updateUserProfile } from '../controllers/authController.js';
import { authenticateFirebase, requireSyncedUser } from '../middlewares/authMiddleware.js';

const router = Router();

router.post('/sync', authenticateFirebase, syncUser);
router.put('/profile', authenticateFirebase, requireSyncedUser, updateUserProfile);
router.put('/fcm-token', authenticateFirebase, requireSyncedUser, updateFcmToken);

export default router;
