import { NestFactory } from '@nestjs/core';
import { Logger, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import helmet from 'helmet';
import { AppModule } from './app.module';

async function bootstrap() {
  const logger = new Logger('StayLoBootstrap');
  const app = await NestFactory.create(AppModule);

  const configService = app.get(ConfigService);
  const port = configService.get<number>('PORT', 3000);
  const nodeEnv = configService.get<string>('NODE_ENV', 'development');

  // 1. Global HTTP Security Headers with Helmet
  app.use(
    helmet({
      contentSecurityPolicy: nodeEnv === 'production' ? undefined : false,
      crossOriginEmbedderPolicy: false,
    }),
  );

  // 2. Strict CORS Configuration
  const rawCorsOrigins = configService.get<string>('CORS_ORIGIN', '*');
  const allowedOrigins = rawCorsOrigins
    .split(',')
    .map((origin) => origin.trim().replace(/^["']|["']$/g, ''))
    .filter(Boolean);

  app.enableCors({
    origin: (origin, callback) => {
      // Allow requests with no origin (such as mobile apps or curl)
      if (!origin) {
        return callback(null, true);
      }

      // In non-production, allow any localhost or 127.0.0.1 origin (e.g. Flutter Web on Chrome)
      if (nodeEnv !== 'production') {
        const isLocalhost = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
        if (isLocalhost) {
          return callback(null, true);
        }
      }

      // Strict CORS_ORIGIN enforcement (in production or for configured external origins)
      if (allowedOrigins.includes('*') || allowedOrigins.includes(origin)) {
        return callback(null, true);
      }

      logger.warn(`Blocked CORS request from unauthorized origin: ${origin}`);
      return callback(new Error(`Origin ${origin} is not allowed by StayLo CORS policy`));
    },
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept'],
    credentials: true,
  });

  // 3. Global API Route Prefix
  app.setGlobalPrefix('api/v1');

  // 4. Strict Global Validation Pipe
  // - whitelist: true (strips unknown properties)
  // - forbidNonWhitelisted: true (throws error if extra fields sent)
  // - transform: true (auto-transforms payload types)
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: {
        enableImplicitConversion: true,
      },
    }),
  );

  // 5. Start listening
  await app.listen(port);
  logger.log(`=======================================================`);
  logger.log(`🚀 StayLo Backend API running in [${nodeEnv}] mode`);
  logger.log(`📡 Server URL:         http://localhost:${port}/api/v1`);
  logger.log(`🩺 Health Check:       http://localhost:${port}/api/v1/health`);
  logger.log(`🔒 Security:           Helmet + Strict CORS + Rate Limiter Active`);
  logger.log(`=======================================================`);
}

bootstrap();
