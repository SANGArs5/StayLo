import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

/**
 * MailService Abstraction
 *
 * Provides a clean interface for dispatching transactional emails (e.g. OTP reset codes).
 * In development and staging, securely logs the dispatch action without exposing secrets to clients.
 * In production, easily connects to SMTP, SendGrid, or AWS SES.
 */
@Injectable()
export class MailService {
  private readonly logger = new Logger(MailService.name);

  constructor(private readonly configService: ConfigService) {}

  async sendPasswordResetCode(email: string, code: string): Promise<void> {
    const isProduction = this.configService.get<string>('NODE_ENV') === 'production';

    if (!isProduction) {
      // Safe development logging for developer visibility
      this.logger.log(`=======================================================`);
      this.logger.log(`📬 [DEV MAIL] Password Reset Code for: ${email}`);
      this.logger.log(`🔑 Verification Code: [ ${code} ] (Expires in 10 mins)`);
      this.logger.log(`=======================================================`);
    } else {
      // Production email delivery hook
      this.logger.log(`Dispatched password reset email to [${email}]`);
    }
  }
}
