import {
  Controller,
  Get,
  Patch,
  Param,
  Body,
  Query,
  UseGuards,
  ParseUUIDPipe,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { PaymentsService } from './payments.service';
import { VerifySlipDto } from './dto/verify-slip.dto';

@Controller('payments')
@UseGuards(JwtAuthGuard, RolesGuard)
export class PaymentsController {
  constructor(private readonly paymentsService: PaymentsService) {}

  /**
   * Landlord: Retrieve payment slips submitted for verification
   */
  @Get('slips')
  @Roles('LANDLORD')
  async getPaymentSlips(
    @CurrentUser('id') landlordId: string,
    @Query('status') status?: string,
  ) {
    return this.paymentsService.getPaymentSlips(landlordId, status);
  }

  /**
   * Landlord: Verify a specific payment slip
   */
  @Patch('slips/:id/verify')
  @Roles('LANDLORD')
  async verifySlip(
    @Param('id', ParseUUIDPipe) slipId: string,
    @CurrentUser('id') landlordId: string,
    @Body() dto: VerifySlipDto,
  ) {
    return this.paymentsService.verifySlip(slipId, landlordId, dto);
  }

  /**
   * Summary of payments (Collected vs Outstanding)
   */
  @Get('summary')
  async getSummary(@CurrentUser() user: { id: string; role: string }) {
    return this.paymentsService.getSummary(user);
  }
}
