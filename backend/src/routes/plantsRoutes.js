import { Router } from 'express';
import { uploadPlantPhoto } from '../config/upload.js';
import {
  addGrowthPhoto,
  createUserPlant,
  getPlantTimeline,
  getRecentPhotos,
  joinPlantByFamilyCode,
  listUserPlants,
  sharePlantWithFamily
} from '../controllers/plantsController.js';
import { authenticateFirebase, requireSyncedUser } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(authenticateFirebase, requireSyncedUser);

router.get('/recent-photos', getRecentPhotos);
router.post('/join-family', joinPlantByFamilyCode);
router.get('/', listUserPlants);
router.post('/', uploadPlantPhoto.single('foto'), createUserPlant);
router.post('/:id/growth-photos', uploadPlantPhoto.single('foto'), addGrowthPhoto);
router.get('/:id/timeline', getPlantTimeline);
router.post('/:id/share-family', sharePlantWithFamily);

export default router;
