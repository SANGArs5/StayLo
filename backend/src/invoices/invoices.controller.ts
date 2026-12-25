import {
  Controller,
  Get,
  Post,
  Patch,
  Body,
  Param,
  Query,
  UseGuards,
  ParseUUIDPipe,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { InvoicesService } from './invoices.service';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { UploadPaymentSlipDto } from './dto/upload-payment-slip.dto';
import { VerifyPaymentDto } from './dto/verify-payment.dto';

@Controller('invoices')
@UseGuards(JwtAuthGuard, RolesGuard)
export class InvoicesController {
  constructor(private readonly invoicesService: InvoicesService) {}

  /**
   * Landlord: Create/Issue a new monthly invoice
   */
  @Post()
  @Roles('LANDLORD')
  async createInvoice(
    @CurrentUser('id') landlordId: string,
    @Body() dto: CreateInvoiceDto,
  ) {
    return this.invoicesService.createInvoice(landlordId, dto);
  }

  /**
   * Get invoices for current user (Landlord or Renter)
   * Supports filtering by status ('ALL', 'PENDING', 'PAID', 'REJECTED')
   */
  @Get()
  async getInvoices(
    @CurrentUser() user: { id: string; role: string },
    @Query('status') status?: string,
  ) {
    return this.invoicesService.findAll(user, status);
  }

  /**
   * Get single invoice by ID with IDOR ownership validation
   */
  @Get(':id')
  async getInvoice(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { id: string; role: string },
  ) {
    return this.invoicesService.findOne(id, user);
  }

  /**
   * Renter: Upload payment receipt slip for an invoice
   */
  @Post(':id/payment-slips')
  @Roles('RENTER')
  async uploadPaymentSlip(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser('id') renterId: string,
    @Body() dto: UploadPaymentSlipDto,
  ) {
    return this.invoicesService.uploadPaymentSlip(id, renterId, dto);
  }

  /**
   * Landlord: Approve or reject payment slip and update invoice atomically
   */
  @Patch(':id/verify-payment')
  @Roles('LANDLORD')
  async verifyPayment(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser('id') landlordId: string,
    @Body() dto: VerifyPaymentDto,
  ) {
    return this.invoicesService.verifyPayment(id, landlordId, dto);
  }
}
