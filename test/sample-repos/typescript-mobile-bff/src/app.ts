import express, { Application, Request, Response, NextFunction } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import compression from 'compression';
import morgan from 'morgan';
import { createServer } from 'http';
import { Server as SocketIOServer } from 'socket.io';
import rateLimit from 'express-rate-limit';

import { config } from './config/environment';
import { logger } from './utils/logger';
import { errorHandler } from './middleware/error.middleware';
import { authMiddleware } from './middleware/auth.middleware';
import { corsMiddleware } from './middleware/cors.middleware';
import { rateLimitMiddleware } from './middleware/rate-limit.middleware';

// Import routes
import authRoutes from './routes/auth.routes';
import userRoutes from './routes/user.routes';
import locationRoutes from './routes/location.routes';
import dashboardRoutes from './routes/dashboard.routes';

// Import WebSocket service
import { WebSocketService } from './services/websocket.service';

/**
 * Mobile Backend for Frontend (BFF) Application
 * 
 * This Express.js application provides:
 * - RESTful APIs for mobile applications
 * - Real-time WebSocket communication
 * - User location services
 * - Authentication and authorization
 * - Data aggregation from multiple backends
 */

class App {
  public app: Application;
  public server: any;
  public io: SocketIOServer;
  private webSocketService: WebSocketService;

  constructor() {
    this.app = express();
    this.server = createServer(this.app);
    this.io = new SocketIOServer(this.server, {
      cors: {
        origin: config.cors.allowedOrigins,
        methods: ['GET', 'POST'],
        credentials: true
      },
      transports: ['websocket', 'polling']
    });

    this.initializeMiddleware();
    this.initializeRoutes();
    this.initializeWebSocket();
    this.initializeErrorHandling();
  }

  /**
   * Initialize Express middleware
   */
  private initializeMiddleware(): void {
    // Security middleware
    this.app.use(helmet({
      contentSecurityPolicy: {
        directives: {
          defaultSrc: ["'self'"],
          styleSrc: ["'self'", "'unsafe-inline'"],
          scriptSrc: ["'self'"],
          imgSrc: ["'self'", "data:", "https:"],
          connectSrc: ["'self'", "ws:", "wss:"]
        }
      }
    }));

    // CORS configuration
    this.app.use(corsMiddleware);

    // Compression for response optimization
    this.app.use(compression());

    // Request parsing
    this.app.use(express.json({ limit: '10mb' }));
    this.app.use(express.urlencoded({ extended: true, limit: '10mb' }));

    // Logging
    if (config.nodeEnv !== 'test') {
      this.app.use(morgan('combined', {
        stream: {
          write: (message: string) => logger.info(message.trim())
        }
      }));
    }

    // Rate limiting
    this.app.use(rateLimitMiddleware);

    // Health check endpoint (before auth middleware)
    this.app.get('/health', (req: Request, res: Response) => {
      res.status(200).json({
        status: 'healthy',
        timestamp: new Date().toISOString(),
        uptime: process.uptime(),
        version: config.version,
        environment: config.nodeEnv
      });
    });

    // API documentation endpoint
    this.app.get('/api/info', (req: Request, res: Response) => {
      res.status(200).json({
        name: 'Mobile BFF API',
        version: config.version,
        description: 'Backend for Frontend service for mobile applications',
        environment: config.nodeEnv,
        features: [
          'User Authentication',
          'Location Services',
          'Real-time WebSocket',
          'Data Aggregation',
          'Mobile Optimization'
        ],
        endpoints: {
          auth: '/api/v1/auth',
          users: '/api/v1/user',
          location: '/api/v1/location',
          dashboard: '/api/v1/dashboard',
          websocket: '/ws'
        },
        documentation: '/api/docs'
      });
    });
  }

  /**
   * Initialize API routes
   */
  private initializeRoutes(): void {
    // Public routes (no authentication required)
    this.app.use('/api/v1/auth', authRoutes);

    // Protected routes (authentication required)
    this.app.use('/api/v1/user', authMiddleware, userRoutes);
    this.app.use('/api/v1/location', authMiddleware, locationRoutes);
    this.app.use('/api/v1/dashboard', authMiddleware, dashboardRoutes);

    // Root endpoint
    this.app.get('/', (req: Request, res: Response) => {
      res.status(200).json({
        message: 'Mobile BFF API',
        version: config.version,
        status: 'running',
        timestamp: new Date().toISOString(),
        links: {
          health: '/health',
          info: '/api/info',
          docs: '/api/docs'
        }
      });
    });

    // 404 handler for undefined routes
    this.app.use('*', (req: Request, res: Response) => {
      res.status(404).json({
        error: 'Route not found',
        message: `The requested route ${req.originalUrl} does not exist`,
        timestamp: new Date().toISOString()
      });
    });
  }

  /**
   * Initialize WebSocket services
   */
  private initializeWebSocket(): void {
    this.webSocketService = new WebSocketService(this.io);
    
    // WebSocket authentication middleware
    this.io.use(async (socket, next) => {
      try {
        const token = socket.handshake.auth.token || socket.handshake.headers.authorization;
        if (!token) {
          return next(new Error('Authentication token required'));
        }

        // Validate token and attach user to socket
        const user = await this.validateSocketToken(token);
        socket.data.user = user;
        next();
      } catch (error) {
        logger.error('WebSocket authentication failed:', error);
        next(new Error('Authentication failed'));
      }
    });

    // Handle WebSocket connections
    this.io.on('connection', (socket) => {
      this.webSocketService.handleConnection(socket);
    });

    logger.info('WebSocket service initialized');
  }

  /**
   * Initialize error handling
   */
  private initializeErrorHandling(): void {
    // Global error handler
    this.app.use(errorHandler);

    // Unhandled promise rejections
    process.on('unhandledRejection', (reason: unknown, promise: Promise<any>) => {
      logger.error('Unhandled Promise Rejection:', {
        reason,
        promise
      });
    });

    // Uncaught exceptions
    process.on('uncaughtException', (error: Error) => {
      logger.error('Uncaught Exception:', error);
      process.exit(1);
    });

    // Graceful shutdown
    process.on('SIGTERM', () => {
      logger.info('SIGTERM received, shutting down gracefully');
      this.server.close(() => {
        logger.info('Process terminated');
        process.exit(0);
      });
    });

    process.on('SIGINT', () => {
      logger.info('SIGINT received, shutting down gracefully');
      this.server.close(() => {
        logger.info('Process terminated');
        process.exit(0);
      });
    });
  }

  /**
   * Validate WebSocket authentication token
   */
  private async validateSocketToken(token: string): Promise<any> {
    // Remove 'Bearer ' prefix if present
    const cleanToken = token.replace('Bearer ', '');
    
    // Import auth service dynamically to avoid circular dependencies
    const { AuthService } = await import('./services/auth.service');
    const authService = new AuthService();
    
    return authService.verifyToken(cleanToken);
  }

  /**
   * Start the server
   */
  public listen(): void {
    this.server.listen(config.port, config.host, () => {
      logger.info(`🚀 Mobile BFF Server running at http://${config.host}:${config.port}`);
      logger.info(`📱 Environment: ${config.nodeEnv}`);
      logger.info(`🔌 WebSocket server enabled`);
      logger.info(`📊 Health check: http://${config.host}:${config.port}/health`);
      logger.info(`📚 API info: http://${config.host}:${config.port}/api/info`);
    });
  }

  /**
   * Get Express application instance
   */
  public getApp(): Application {
    return this.app;
  }

  /**
   * Get HTTP server instance
   */
  public getServer(): any {
    return this.server;
  }

  /**
   * Get Socket.IO instance
   */
  public getIO(): SocketIOServer {
    return this.io;
  }
}

export default App;
