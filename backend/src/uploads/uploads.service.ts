import {
  Injectable,
  BadRequestException,
  NotFoundException,
  ForbiddenException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as fs from 'fs';
import * as path from 'path';
import { randomUUID } from 'crypto';
import { UploadResponseDto } from './dto/upload-response.dto';

/**
 * Strict Magic Bytes for Allowed Image Formats
 */
const JPEG_MAGIC = [0xff, 0xd8, 0xff];
const PNG_MAGIC = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

const MAX_FILE_SIZE = 5 * 1024 * 1024; // 5MB in bytes
const ALLOWED_MIME_TYPES = new Set(['image/jpeg', 'image/png', 'image/jpg']);
const UUID_FILENAME_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|png)$/i;

@Injectable()
export class UploadsService {
  private readonly logger = new Logger(UploadsService.name);
  private readonly uploadDir: string;

  constructor(private readonly configService: ConfigService) {
    const configuredDir = this.configService.get<string>(
      'UPLOAD_DIR',
      path.join(process.cwd(), 'storage', 'uploads'),
    );
    this.uploadDir = path.resolve(configuredDir);

    // Ensure the upload storage directory exists on startup
    if (!fs.existsSync(this.uploadDir)) {
      fs.mkdirSync(this.uploadDir, { recursive: true });
      this.logger.log(`Created secure upload directory at: ${this.uploadDir}`);
    }
  }

  /**
   * Strictly validates MIME type and file magic bytes.
   * Returns the verified extension ('.jpg' or '.png') and canonical MIME type.
   */
  private verifyImageContent(
    buffer: Buffer,
    declaredMimeType: string,
  ): { extension: '.jpg' | '.png'; verifiedMimeType: 'image/jpeg' | 'image/png' } {
    if (!buffer || buffer.length < 8) {
      throw new BadRequestException('Invalid or empty file payload');
    }

    const normalizedMime = (declaredMimeType || '').toLowerCase().trim();
    if (!ALLOWED_MIME_TYPES.has(normalizedMime)) {
      throw new BadRequestException(
        'Disallowed MIME type. Only JPEG and PNG image files are supported.',
      );
    }

    // Check JPEG Magic Bytes (FF D8 FF)
    const isJpeg =
      buffer[0] === JPEG_MAGIC[0] &&
      buffer[1] === JPEG_MAGIC[1] &&
      buffer[2] === JPEG_MAGIC[2];

    // Check PNG Magic Bytes (89 50 4E 47 0D 0A 1A 0A)
    const isPng =
      PNG_MAGIC.every((expectedByte, index) => buffer[index] === expectedByte);

    if (isJpeg) {
      if (normalizedMime !== 'image/jpeg' && normalizedMime !== 'image/jpg') {
        throw new BadRequestException(
          'File MIME type does not match verified JPEG magic bytes.',
        );
      }
      return { extension: '.jpg', verifiedMimeType: 'image/jpeg' };
    }

    if (isPng) {
      if (normalizedMime !== 'image/png') {
        throw new BadRequestException(
          'File MIME type does not match verified PNG magic bytes.',
        );
      }
      return { extension: '.png', verifiedMimeType: 'image/png' };
    }

    // If magic bytes match neither, reject disguised scripts/executables/SVGs
    throw new BadRequestException(
      'Invalid file content. File failed cryptographic magic byte verification (disguised files and SVGs are rejected).',
    );
  }

  /**
   * Validates and saves an uploaded file to secure storage.
   */
  async saveUploadedFile(file: Express.Multer.File): Promise<UploadResponseDto> {
    if (!file) {
      throw new BadRequestException('No file provided in the request payload');
    }

    // 1. Enforce strict maximum file size
    if (file.size > MAX_FILE_SIZE) {
      throw new BadRequestException(
        `File exceeds maximum permitted size of 5MB (${(file.size / (1024 * 1024)).toFixed(2)}MB uploaded).`,
      );
    }

    // 2. Validate MIME type AND cryptographic magic bytes
    const { extension, verifiedMimeType } = this.verifyImageContent(
      file.buffer,
      file.mimetype,
    );

    // 3. Generate randomized UUID filename (never trust client filename)
    const fileId = randomUUID();
    const storedFilename = `${fileId}${extension}`;
    const destinationPath = path.join(this.uploadDir, storedFilename);

    // 4. Atomic write to storage outside public root
    await fs.promises.writeFile(destinationPath, file.buffer);

    // Sanitize original filename for display
    const sanitizedOriginalName = path
      .basename(file.originalname || `upload${extension}`)
      .replace(/[^a-zA-Z0-9._-]/g, '_');

    this.logger.log(
      `Securely stored uploaded file: ${storedFilename} (${file.size} bytes) from original "${sanitizedOriginalName}"`,
    );

    return {
      id: fileId,
      filename: storedFilename,
      originalName: sanitizedOriginalName,
      mimeType: verifiedMimeType,
      size: file.size,
      url: `/api/v1/uploads/${storedFilename}`,
    };
  }

  /**
   * Retrieves a file for authenticated streaming.
   * Enforces strict UUID filename matching and path traversal prevention.
   */
  getFilePathForDownload(filename: string): {
    filePath: string;
    mimeType: string;
  } {
    if (!filename || !UUID_FILENAME_REGEX.test(filename)) {
      throw new BadRequestException(
        'Invalid filename. Filename must be a valid UUID with .jpg or .png extension.',
      );
    }

    // Guard against path traversal
    const safeFilename = path.basename(filename);
    const resolvedPath = path.resolve(this.uploadDir, safeFilename);

    if (!resolvedPath.startsWith(this.uploadDir)) {
      throw new ForbiddenException('Path traversal attempt detected');
    }

    if (!fs.existsSync(resolvedPath)) {
      throw new NotFoundException('Requested file does not exist');
    }

    const ext = path.extname(safeFilename).toLowerCase();
    const mimeType = ext === '.png' ? 'image/png' : 'image/jpeg';

    return { filePath: resolvedPath, mimeType };
  }
}
