import { Controller, Get, HttpStatus, ServiceUnavailableException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

/**
 * Health Controller
 *
 * Exposes GET /api/v1/health
 * Verifies server uptime and active database connectivity against PostgreSQL.
 */
@Controller('health')
export class HealthController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  async check() {
    const dbHealth = await this.prisma.isHealthy();

    if (!dbHealth.healthy) {
      throw new ServiceUnavailableException({
        status: 'error',
        info: {
          database: {
            status: 'down',
            latencyMs: dbHealth.latencyMs,
          },
        },
        timestamp: new Date().toISOString(),
        uptime: process.uptime(),
      });
    }

    return {
      status: 'ok',
      info: {
        database: {
          status: 'up',
          latencyMs: dbHealth.latencyMs,
        },
      },
      timestamp: new Date().toISOString(),
      uptime: process.uptime(),
    };
  }
}
