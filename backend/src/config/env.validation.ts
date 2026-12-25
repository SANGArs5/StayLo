import * as Joi from 'joi';

/**
 * Strict Environment Variable Validation Schema
 *
 * Ensures the application fails fast during bootstrap if critical secrets
 * or connection parameters are missing.
 */
export const envValidationSchema = Joi.object({
  NODE_ENV: Joi.string()
    .valid('development', 'production', 'test', 'provision')
    .default('development'),

  PORT: Joi.number().default(3000),

  DATABASE_URL: Joi.string()
    .uri({ scheme: ['postgresql', 'postgres'] })
    .required()
    .messages({
      'any.required': 'DATABASE_URL is required in .env for PostgreSQL connection',
      'string.uri': 'DATABASE_URL must be a valid postgresql:// URI',
    }),

  JWT_ACCESS_SECRET: Joi.string()
    .min(16)
    .required()
    .messages({
      'any.required': 'JWT_ACCESS_SECRET is required in .env',
      'string.min': 'JWT_ACCESS_SECRET must be at least 16 characters long for security',
    }),

  JWT_REFRESH_SECRET: Joi.string()
    .min(16)
    .required()
    .messages({
      'any.required': 'JWT_REFRESH_SECRET is required in .env',
      'string.min': 'JWT_REFRESH_SECRET must be at least 16 characters long for security',
    }),

  CORS_ORIGIN: Joi.string()
    .required()
    .messages({
      'any.required': 'CORS_ORIGIN is required in .env (comma-separated origins allowed)',
    }),

  THROTTLE_TTL: Joi.number().default(60000),
  THROTTLE_LIMIT: Joi.number().default(100),
});
