import { Request, Response, NextFunction } from 'express';
import { LocationService } from '../services/location.service';
import { CacheService } from '../utils/cache';
import { logger } from '../utils/logger';
import { 
  getCurrentLocationSchema,
  updateLocationSchema,
  getLocationHistorySchema,
  getNearbySchema,
  createGeofenceSchema
} from '../utils/validation';
import { 
  LocationUpdateRequest,
  LocationHistoryQuery,
  NearbyQuery,
  GeofenceRequest,
  ApiResponse
} from '../types/api.types';

/**
 * Location Controller
 * 
 * Handles all location-related endpoints for mobile applications:
 * - Current location retrieval and updates
 * - Location history with pagination
 * - Nearby users and places search
 * - Geofence management
 * - Privacy and sharing controls
 */

export class LocationController {
  private locationService: LocationService;
  private cacheService: CacheService;

  constructor() {
    this.locationService = new LocationService();
    this.cacheService = new CacheService();
  }

  /**
   * Get user's current location
   * GET /api/v1/location/current
   */
  public getCurrentLocation = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      const userId = req.user.id;
      
      // Check cache first for performance
      const cacheKey = `location:current:${userId}`;
      const cachedLocation = await this.cacheService.get(cacheKey);
      
      if (cachedLocation) {
        logger.info(`Current location retrieved from cache for user ${userId}`);
        res.status(200).json({
          success: true,
          data: cachedLocation,
          cached: true,
          timestamp: new Date().toISOString()
        });
        return;
      }

      // Get location from database
      const location = await this.locationService.getCurrentLocation(userId);
      
      if (!location) {
        res.status(404).json({
          success: false,
          error: 'Location not found',
          message: 'User location has not been set or is not available'
        });
        return;
      }

      // Cache for 5 minutes
      await this.cacheService.set(cacheKey, location, 300);
      
      logger.info(`Current location retrieved for user ${userId}`);
      res.status(200).json({
        success: true,
        data: location,
        cached: false,
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error getting current location:', error);
      next(error);
    }
  };

  /**
   * Update user's location
   * POST /api/v1/location/update
   */
  public updateLocation = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      // Validate request
      const { error, value } = updateLocationSchema.validate(req.body);
      if (error) {
        res.status(400).json({
          success: false,
          error: 'Validation error',
          details: error.details.map(d => d.message)
        });
        return;
      }

      const userId = req.user.id;
      const locationData: LocationUpdateRequest = value;

      // Add timestamp and user ID
      const locationUpdate = {
        ...locationData,
        userId,
        timestamp: new Date(),
        source: 'mobile_app'
      };

      // Update location
      const updatedLocation = await this.locationService.updateLocation(locationUpdate);

      // Invalidate cache
      const cacheKey = `location:current:${userId}`;
      await this.cacheService.delete(cacheKey);

      // Broadcast real-time update to connected clients
      await this.locationService.broadcastLocationUpdate(userId, updatedLocation);

      logger.info(`Location updated for user ${userId}`, {
        latitude: locationData.latitude,
        longitude: locationData.longitude,
        accuracy: locationData.accuracy
      });

      res.status(200).json({
        success: true,
        data: updatedLocation,
        message: 'Location updated successfully',
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error updating location:', error);
      next(error);
    }
  };

  /**
   * Get user's location history
   * GET /api/v1/location/history
   */
  public getLocationHistory = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      // Validate query parameters
      const { error, value } = getLocationHistorySchema.validate(req.query);
      if (error) {
        res.status(400).json({
          success: false,
          error: 'Validation error',
          details: error.details.map(d => d.message)
        });
        return;
      }

      const userId = req.user.id;
      const query: LocationHistoryQuery = value;

      // Set defaults
      const limit = query.limit || 50;
      const offset = query.offset || 0;
      const startDate = query.startDate ? new Date(query.startDate) : null;
      const endDate = query.endDate ? new Date(query.endDate) : null;

      // Get location history
      const history = await this.locationService.getLocationHistory(userId, {
        limit,
        offset,
        startDate,
        endDate
      });

      // Get total count for pagination
      const totalCount = await this.locationService.getLocationHistoryCount(userId, {
        startDate,
        endDate
      });

      logger.info(`Location history retrieved for user ${userId}`, {
        count: history.length,
        limit,
        offset
      });

      res.status(200).json({
        success: true,
        data: {
          locations: history,
          pagination: {
            limit,
            offset,
            total: totalCount,
            hasMore: offset + limit < totalCount
          }
        },
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error getting location history:', error);
      next(error);
    }
  };

  /**
   * Find nearby users or places
   * GET /api/v1/location/nearby
   */
  public getNearby = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      // Validate query parameters
      const { error, value } = getNearbySchema.validate(req.query);
      if (error) {
        res.status(400).json({
          success: false,
          error: 'Validation error',
          details: error.details.map(d => d.message)
        });
        return;
      }

      const userId = req.user.id;
      const query: NearbyQuery = value;

      // Set defaults
      const radius = query.radius || 1000; // 1km default
      const limit = query.limit || 20;
      const type = query.type || 'users';

      // Get user's current location
      const userLocation = await this.locationService.getCurrentLocation(userId);
      if (!userLocation) {
        res.status(400).json({
          success: false,
          error: 'Location required',
          message: 'User location is required to find nearby items'
        });
        return;
      }

      // Find nearby items
      const nearbyItems = await this.locationService.findNearby({
        latitude: userLocation.latitude,
        longitude: userLocation.longitude,
        radius,
        limit,
        type,
        excludeUserId: userId
      });

      logger.info(`Nearby search performed for user ${userId}`, {
        type,
        radius,
        resultsCount: nearbyItems.length
      });

      res.status(200).json({
        success: true,
        data: {
          items: nearbyItems,
          searchCriteria: {
            center: {
              latitude: userLocation.latitude,
              longitude: userLocation.longitude
            },
            radius,
            type,
            limit
          }
        },
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error finding nearby items:', error);
      next(error);
    }
  };

  /**
   * Create geofence
   * POST /api/v1/location/geofence
   */
  public createGeofence = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      // Validate request
      const { error, value } = createGeofenceSchema.validate(req.body);
      if (error) {
        res.status(400).json({
          success: false,
          error: 'Validation error',
          details: error.details.map(d => d.message)
        });
        return;
      }

      const userId = req.user.id;
      const geofenceData: GeofenceRequest = value;

      // Create geofence
      const geofence = await this.locationService.createGeofence(userId, geofenceData);

      logger.info(`Geofence created for user ${userId}`, {
        name: geofenceData.name,
        radius: geofenceData.radius,
        center: geofenceData.center
      });

      res.status(201).json({
        success: true,
        data: geofence,
        message: 'Geofence created successfully',
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error creating geofence:', error);
      next(error);
    }
  };

  /**
   * Get user's geofences
   * GET /api/v1/location/geofences
   */
  public getGeofences = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      const userId = req.user.id;

      const geofences = await this.locationService.getUserGeofences(userId);

      logger.info(`Geofences retrieved for user ${userId}`, {
        count: geofences.length
      });

      res.status(200).json({
        success: true,
        data: geofences,
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error getting geofences:', error);
      next(error);
    }
  };

  /**
   * Delete geofence
   * DELETE /api/v1/location/geofence/:id
   */
  public deleteGeofence = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      const userId = req.user.id;
      const geofenceId = req.params.id;

      if (!geofenceId) {
        res.status(400).json({
          success: false,
          error: 'Missing geofence ID'
        });
        return;
      }

      // Delete geofence
      const deleted = await this.locationService.deleteGeofence(userId, geofenceId);

      if (!deleted) {
        res.status(404).json({
          success: false,
          error: 'Geofence not found'
        });
        return;
      }

      logger.info(`Geofence deleted for user ${userId}`, { geofenceId });

      res.status(200).json({
        success: true,
        message: 'Geofence deleted successfully',
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error deleting geofence:', error);
      next(error);
    }
  };

  /**
   * Update location sharing preferences
   * PUT /api/v1/location/sharing
   */
  public updateSharingPreferences = async (
    req: Request,
    res: Response,
    next: NextFunction
  ): Promise<void> => {
    try {
      const userId = req.user.id;
      const { shareLocation, shareWithFriends, shareRadius } = req.body;

      const preferences = await this.locationService.updateSharingPreferences(userId, {
        shareLocation: shareLocation !== undefined ? shareLocation : true,
        shareWithFriends: shareWithFriends !== undefined ? shareWithFriends : true,
        shareRadius: shareRadius || 1000
      });

      logger.info(`Location sharing preferences updated for user ${userId}`);

      res.status(200).json({
        success: true,
        data: preferences,
        message: 'Sharing preferences updated successfully',
        timestamp: new Date().toISOString()
      });

    } catch (error) {
      logger.error('Error updating sharing preferences:', error);
      next(error);
    }
  };
}
