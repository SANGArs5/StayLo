import {
  ExceptionFilter,
  Catch,
  ArgumentsHost,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Request, Response } from 'express';

/**
 * Global Exception Filter
 *
 * Sanitizes all outgoing error responses:
 * - Prevents raw database errors (Prisma codes, SQL queries) from leaking to clients.
 * - Suppresses internal stack traces in production.
 * - Formats consistent API error responses: { statusCode, message, timestamp, path }.
 */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger(AllExceptionsFilter.name);

  catch(exception: unknown, host: ArgumentsHost) {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();

    const isProduction = process.env.NODE_ENV === 'production';

    let status = HttpStatus.INTERNAL_SERVER_ERROR;
    let message: string | object = 'Internal server error';

    if (exception instanceof HttpException) {
      status = exception.getStatus();
      const res = exception.getResponse();
      message = typeof res === 'object' && res !== null && 'message' in res
        ? (res as { message: string | string[] }).message
        : res;
    } else {
      // Check for Prisma or other database errors
      const errorString = String(exception);
      const isDatabaseError =
        errorString.includes('Prisma') ||
        errorString.includes('prisma') ||
        errorString.includes('SQL') ||
        errorString.includes('database');

      // Log the full internal error server-side
      this.logger.error(
        `Unhandled Exception at ${request.method} ${request.url}: ${errorString}`,
        exception instanceof Error ? exception.stack : undefined,
      );

      if (isProduction) {
        status = HttpStatus.INTERNAL_SERVER_ERROR;
        message = 'An unexpected internal error occurred. Please contact support if the problem persists.';
      } else {
        // In development, give clear guidance while sanitizing secrets
        status = isDatabaseError
          ? HttpStatus.SERVICE_UNAVAILABLE
          : HttpStatus.INTERNAL_SERVER_ERROR;
        message = isDatabaseError
          ? 'Database operation failed. Ensure PostgreSQL container is running and healthy.'
          : (exception instanceof Error ? exception.message : 'Internal Server Error');
      }
    }

    response.status(status).json({
      statusCode: status,
      message,
      timestamp: new Date().toISOString(),
      path: request.url,
    });
  }
}
