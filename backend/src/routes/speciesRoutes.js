import { Router } from 'express';
import { generateSpeciesProfile, listSpecies } from '../controllers/speciesController.js';
import { authenticateFirebase, requireSyncedUser } from '../middlewares/authMiddleware.js';

const router = Router();

router.get('/', listSpecies);
router.post('/generate-profile', authenticateFirebase, requireSyncedUser, generateSpeciesProfile);

export default router;
