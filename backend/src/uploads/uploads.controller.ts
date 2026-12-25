import {
  Controller,
  Post,
  Get,
  Param,
  UseGuards,
  UseInterceptors,
  UploadedFile,
  Res,
  HttpStatus,
  HttpCode,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { memoryStorage } from 'multer';
import { Response } from 'express';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { UploadsService } from './uploads.service';
import { UploadResponseDto } from './dto/upload-response.dto';

@Controller('uploads')
@UseGuards(JwtAuthGuard)
export class UploadsController {
  constructor(private readonly uploadsService: UploadsService) {}

  /**
   * Secure Upload Endpoint
   * - Protected by JwtAuthGuard
   * - Enforces 5MB limit
   * - Validates MIME type AND magic bytes
   * - Generates randomized UUID filename
   * - Stores outside public root
   */
  @Post()
  @HttpCode(HttpStatus.CREATED)
  @UseInterceptors(
    FileInterceptor('file', {
      storage: memoryStorage(),
      limits: {
        fileSize: 5 * 1024 * 1024, // 5MB limit
        files: 1,
      },
    }),
  )
  async uploadFile(
    @UploadedFile() file: Express.Multer.File,
  ): Promise<UploadResponseDto> {
    return this.uploadsService.saveUploadedFile(file);
  }

  /**
   * Secure Authenticated File Download / View Endpoint
   * - Protected by JwtAuthGuard (private payment slips and KHQR cannot be scraped anonymously)
   * - Validates UUID filename pattern to prevent directory traversal
   * - Sets security headers: nosniff, sandboxed CSP, and private cache control
   */
  @Get(':filename')
  downloadFile(
    @Param('filename') filename: string,
    @Res() res: Response,
  ): void {
    const { filePath, mimeType } =
      this.uploadsService.getFilePathForDownload(filename);

    res.setHeader('Content-Type', mimeType);
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
    res.setHeader('Cache-Control', 'private, no-transform, max-age=86400');

    res.sendFile(filePath);
  }
}
