import {
  Injectable,
  ConflictException,
  UnauthorizedException,
  BadRequestException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import * as crypto from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { MailService } from './mail/mail.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { ForgotPasswordDto } from './dto/forgot-password.dto';
import { VerifyResetCodeDto } from './dto/verify-reset-code.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { UserRole } from '@prisma/client';

export interface AuthTokens {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

export interface SanitizedUser {
  id: string;
  email: string;
  username: string;
  fullName: string;
  phoneNumber?: string | null;
  role: UserRole;
  isActive: boolean;
  createdAt: Date;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  // Constant dummy hash used for constant-time comparisons when user does not exist
  private readonly dummyHash =
    '$2b$12$K8j7m9p3q1r5t8v2x4z6ue80zJ7KzC6w1z5y7a9c3e5g7i9k1m3o';

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
    private readonly mailService: MailService,
  ) {}

  // ==========================================
  // 1. REGISTER
  // ==========================================
  async register(dto: RegisterDto): Promise<{ user: SanitizedUser; tokens: AuthTokens }> {
    const normalizedEmail = dto.email.toLowerCase().trim();
    const normalizedUsername = dto.username.toLowerCase().trim();

    // Check for duplicate email or username
    const existing = await this.prisma.user.findFirst({
      where: {
        OR: [{ email: normalizedEmail }, { username: normalizedUsername }],
      },
    });

    if (existing) {
      if (existing.email === normalizedEmail) {
        throw new ConflictException('An account with this email address already exists');
      }
      throw new ConflictException('An account with this username already exists');
    }

    // Strong password hash with bcrypt cost = 12
    const passwordHash = await bcrypt.hash(dto.password, 12);

    // Create user in database
    const user = await this.prisma.user.create({
      data: {
        email: normalizedEmail,
        username: normalizedUsername,
        fullName: dto.full_name.trim(),
        phoneNumber: dto.phone_number?.trim() || null,
        passwordHash,
        role: dto.role,
        isActive: true,
      },
    });

    // Generate tokens
    const tokens = await this.createTokenPair(
      user.id,
      user.email,
      user.username,
      user.role,
    );

    this.logger.log(`New user registered: ${user.username} (${user.role})`);

    return {
      user: this.sanitizeUser(user),
      tokens,
    };
  }

  // ==========================================
  // 2. LOGIN
  // ==========================================
  async login(dto: LoginDto): Promise<{ user: SanitizedUser; tokens: AuthTokens }> {
    const identifier = dto.username.toLowerCase().trim();

    // Find by username or email
    const user = await this.prisma.user.findFirst({
      where: {
        OR: [{ username: identifier }, { email: identifier }],
      },
    });

    // Constant-time execution protection: verify dummy hash if user doesn't exist
    if (!user) {
      await bcrypt.compare(dto.password, this.dummyHash);
      throw new UnauthorizedException('Invalid credentials');
    }

    if (!user.isActive) {
      throw new UnauthorizedException('Account has been deactivated. Please contact support.');
    }

    const isPasswordValid = await bcrypt.compare(dto.password, user.passwordHash);

    if (!isPasswordValid) {
      throw new UnauthorizedException('Invalid credentials');
    }

    // Verify room_number for RENTER accounts when provided
    if (
      user.role === 'RENTER' &&
      dto.room_number &&
      dto.room_number.trim().length > 0
    ) {
      const activeLease = await this.prisma.lease.findFirst({
        where: {
          renterId: user.id,
          status: 'ACTIVE',
        },
        include: {
          room: true,
        },
        orderBy: { createdAt: 'desc' },
      });

      if (activeLease && activeLease.room) {
        const inputRoom = dto.room_number.trim().toLowerCase();
        const leasedRoom = activeLease.room.roomNumber.trim().toLowerCase();
        const inputDigits = inputRoom.replace(/^(room\s*|unit\s*|#)/i, '').trim();
        const leasedDigits = leasedRoom.replace(/^(room\s*|unit\s*|#)/i, '').trim();

        if (inputRoom !== leasedRoom && inputDigits !== leasedDigits) {
          throw new UnauthorizedException('Invalid credentials');
        }
      }
    }

    // Generate rotated tokens
    const tokens = await this.createTokenPair(
      user.id,
      user.email,
      user.username,
      user.role,
    );

    this.logger.log(`User signed in: ${user.username}`);

    return {
      user: this.sanitizeUser(user),
      tokens,
    };
  }

  // ==========================================
  // 3. REFRESH TOKEN (WITH ROTATION & REUSE DETECTION)
  // ==========================================
  async refresh(refreshToken: string): Promise<AuthTokens> {
    if (!refreshToken) {
      throw new UnauthorizedException('Refresh token is required');
    }

    const tokenHash = this.hashToken(refreshToken);

    const storedToken = await this.prisma.refreshToken.findFirst({
      where: { tokenHash },
      include: { user: true },
    });

    if (!storedToken) {
      throw new UnauthorizedException('Invalid refresh token');
    }

    // Automatic Token Reuse Detection:
    // If a revoked token is used again, this signals a stolen/intercepted session.
    // Invalidate all tokens for this user immediately!
    if (storedToken.revokedAt !== null) {
      this.logger.warn(
        `🚨 SECURITY ALERT: Token reuse detected for user ${storedToken.userId}! Revoking all sessions.`,
      );

      await this.prisma.refreshToken.updateMany({
        where: { userId: storedToken.userId, revokedAt: null },
        data: { revokedAt: new Date() },
      });

      throw new UnauthorizedException(
        'Security alert: Token reuse detected. All active sessions have been invalidated. Please sign in again.',
      );
    }

    // Check expiration
    if (storedToken.expiresAt < new Date()) {
      throw new UnauthorizedException('Refresh token has expired. Please sign in again.');
    }

    // Check user status
    if (!storedToken.user || !storedToken.user.isActive) {
      throw new UnauthorizedException('User account is inactive or no longer exists');
    }

    // Revoke the old token and issue a new token pair in a transaction
    const [_, newTokens] = await this.prisma.$transaction(async (tx) => {
      // 1. Revoke the old token
      await tx.refreshToken.update({
        where: { id: storedToken.id },
        data: { revokedAt: new Date() },
      });

      // 2. Generate new token pair
      const tokens = await this.generateTokenValues(
        storedToken.user.id,
        storedToken.user.email,
        storedToken.user.username,
        storedToken.user.role,
      );

      // 3. Store new refresh token hash
      const newHash = this.hashToken(tokens.refreshToken);
      const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000); // 7 days

      await tx.refreshToken.create({
        data: {
          userId: storedToken.user.id,
          tokenHash: newHash,
          expiresAt,
        },
      });

      return [true, tokens];
    });

    this.logger.log(`Rotated refresh token for user ${storedToken.user.username}`);
    return newTokens;
  }

  // ==========================================
  // 4. LOGOUT
  // ==========================================
  async logout(userId: string, refreshToken?: string): Promise<{ message: string }> {
    if (refreshToken) {
      const tokenHash = this.hashToken(refreshToken);
      await this.prisma.refreshToken.updateMany({
        where: { tokenHash, revokedAt: null },
        data: { revokedAt: new Date() },
      });
    } else {
      // Invalidate all active refresh tokens for this user
      await this.prisma.refreshToken.updateMany({
        where: { userId, revokedAt: null },
        data: { revokedAt: new Date() },
      });
    }

    return { message: 'Successfully logged out and session revoked' };
  }

  // ==========================================
  // 5. 3-STEP FORGOT PASSWORD FLOW
  // ==========================================

  // Step 1: Request Code
  async forgotPassword(dto: ForgotPasswordDto): Promise<{ message: string }> {
    const email = dto.email.toLowerCase().trim();
    const user = await this.prisma.user.findUnique({
      where: { email },
    });

    // Always return generic message to prevent account enumeration
    const genericResponse = {
      message:
        'If an account with this email exists, a 6-digit verification code has been sent.',
    };

    if (!user || !user.isActive) {
      return genericResponse;
    }

    // Invalidate prior unused codes for this user
    await this.prisma.passwordResetCode.updateMany({
      where: { userId: user.id, usedAt: null },
      data: { usedAt: new Date() },
    });

    // Generate cryptographically secure 6-digit numeric code
    const rawCode = crypto.randomInt(100000, 1000000).toString();
    const codeHash = this.hashToken(rawCode);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 minutes

    // Store hashed code in database
    await this.prisma.passwordResetCode.create({
      data: {
        userId: user.id,
        codeHash,
        expiresAt,
        attemptsCount: 0,
      },
    });

    // Dispatch notification
    await this.mailService.sendPasswordResetCode(user.email, rawCode);

    return genericResponse;
  }

  // Step 2: Verify Code
  async verifyResetCode(dto: VerifyResetCodeDto): Promise<{ valid: boolean; message: string }> {
    const email = dto.email.toLowerCase().trim();
    const user = await this.prisma.user.findUnique({
      where: { email },
    });

    if (!user) {
      throw new BadRequestException('Invalid or expired verification code');
    }

    // Find latest unused code
    const resetRecord = await this.prisma.passwordResetCode.findFirst({
      where: { userId: user.id, usedAt: null },
      orderBy: { createdAt: 'desc' },
    });

    if (!resetRecord || resetRecord.expiresAt < new Date()) {
      throw new BadRequestException('Invalid or expired verification code');
    }

    // Enforce max 5 attempts to prevent brute force
    if (resetRecord.attemptsCount >= 5) {
      await this.prisma.passwordResetCode.update({
        where: { id: resetRecord.id },
        data: { usedAt: new Date() },
      });
      throw new BadRequestException(
        'Maximum verification attempts exceeded. Please request a new code.',
      );
    }

    // Increment attempts count
    await this.prisma.passwordResetCode.update({
      where: { id: resetRecord.id },
      data: { attemptsCount: resetRecord.attemptsCount + 1 },
    });

    // Verify hash in constant-time
    const inputHash = this.hashToken(dto.code.trim());
    const isMatch = crypto.timingSafeEqual(
      Buffer.from(inputHash),
      Buffer.from(resetRecord.codeHash),
    );

    if (!isMatch) {
      const remaining = 5 - (resetRecord.attemptsCount + 1);
      throw new BadRequestException(
        `Invalid verification code. ${remaining > 0 ? `${remaining} attempts remaining.` : 'Code locked.'}`,
      );
    }

    return {
      valid: true,
      message: 'Reset code verified successfully',
    };
  }

  // Step 3: Reset Password
  async resetPassword(dto: ResetPasswordDto): Promise<{ message: string }> {
    const email = dto.email.toLowerCase().trim();
    const user = await this.prisma.user.findUnique({
      where: { email },
    });

    if (!user) {
      throw new BadRequestException('Invalid or expired verification code');
    }

    const resetRecord = await this.prisma.passwordResetCode.findFirst({
      where: { userId: user.id, usedAt: null },
      orderBy: { createdAt: 'desc' },
    });

    if (!resetRecord || resetRecord.expiresAt < new Date()) {
      throw new BadRequestException('Invalid or expired verification code');
    }

    if (resetRecord.attemptsCount >= 5) {
      throw new BadRequestException(
        'Maximum verification attempts exceeded. Please request a new code.',
      );
    }

    const inputHash = this.hashToken(dto.code.trim());
    const isMatch = crypto.timingSafeEqual(
      Buffer.from(inputHash),
      Buffer.from(resetRecord.codeHash),
    );

    if (!isMatch) {
      throw new BadRequestException('Invalid verification code');
    }

    // Hash new password with cost = 12
    const passwordHash = await bcrypt.hash(dto.new_password, 12);

    // Apply updates in a transaction
    await this.prisma.$transaction([
      // 1. Update user password
      this.prisma.user.update({
        where: { id: user.id },
        data: { passwordHash },
      }),
      // 2. Mark reset code as used
      this.prisma.passwordResetCode.update({
        where: { id: resetRecord.id },
        data: { usedAt: new Date() },
      }),
      // 3. Invalidate all active refresh tokens for security
      this.prisma.refreshToken.updateMany({
        where: { userId: user.id, revokedAt: null },
        data: { revokedAt: new Date() },
      }),
    ]);

    this.logger.log(`Password reset completed for user ${user.username}`);

    return {
      message:
        'Password has been reset successfully. Please sign in with your new password.',
    };
  }

  // ==========================================
  // HELPER METHODS
  // ==========================================

  private async createTokenPair(
    userId: string,
    email: string,
    username: string,
    role: UserRole,
  ): Promise<AuthTokens> {
    const tokens = await this.generateTokenValues(userId, email, username, role);

    // Store refresh token hash in database with 7-day expiration
    const tokenHash = this.hashToken(tokens.refreshToken);
    const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);

    await this.prisma.refreshToken.create({
      data: {
        userId,
        tokenHash,
        expiresAt,
      },
    });

    return tokens;
  }

  private async generateTokenValues(
    userId: string,
    email: string,
    username: string,
    role: UserRole,
  ): Promise<AuthTokens> {
    const payload = {
      sub: userId,
      email,
      username,
      role,
    };

    const accessToken = await this.jwtService.signAsync(payload, {
      secret: this.configService.get<string>('JWT_ACCESS_SECRET'),
      expiresIn: '15m',
    });

    // High-entropy 64-character random refresh token
    const refreshToken = crypto.randomBytes(32).toString('hex');

    return {
      accessToken,
      refreshToken,
      expiresIn: 900, // 15 minutes in seconds
    };
  }

  private hashToken(token: string): string {
    return crypto.createHash('sha256').update(token).digest('hex');
  }

  private sanitizeUser(user: any): SanitizedUser {
    return {
      id: user.id,
      email: user.email,
      username: user.username,
      fullName: user.fullName,
      phoneNumber: user.phoneNumber,
      role: user.role,
      isActive: user.isActive,
      createdAt: user.createdAt,
    };
  }
}
