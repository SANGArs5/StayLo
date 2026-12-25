import {
  Controller,
  Get,
  Post,
  Patch,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
  ParseUUIDPipe,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { LeasesService } from './leases.service';
import { CreateLeaseDto } from './dto/create-lease.dto';

@Controller('leases')
@UseGuards(JwtAuthGuard, RolesGuard)
export class LeasesController {
  constructor(private readonly leasesService: LeasesService) {}

  /**
   * Landlord: Get all leases, optionally filtered by status ('ALL', 'ACTIVE', 'TERMINATED')
   */
  @Get()
  @Roles('LANDLORD')
  async getLandlordLeases(
    @CurrentUser('id') landlordId: string,
    @Query('status') status?: 'ALL' | 'ACTIVE' | 'TERMINATED',
  ) {
    return this.leasesService.findAllForLandlord(landlordId, status);
  }

  /**
   * Renter: Get own active lease details
   */
  @Get('my-active')
  @Roles('RENTER')
  async getMyActiveLease(@CurrentUser('id') renterId: string) {
    return this.leasesService.findActiveForRenter(renterId);
  }

  /**
   * Landlord: Look up registered renters for lease assignment
   */
  @Get('renters-lookup')
  @Roles('LANDLORD')
  async lookupRenters(@Query('query') query?: string) {
    return this.leasesService.lookupRenters(query);
  }

  /**
   * Landlord: Assign new lease (creates lease + updates room to OCCUPIED atomically)
   */
  @Post()
  @Roles('LANDLORD')
  @HttpCode(HttpStatus.CREATED)
  async createLease(
    @CurrentUser('id') landlordId: string,
    @Body() dto: CreateLeaseDto,
  ) {
    return this.leasesService.createLease(landlordId, dto);
  }

  /**
   * Landlord: Terminate active lease (sets lease TERMINATED + room AVAILABLE atomically)
   */
  @Patch(':id/terminate')
  @Roles('LANDLORD')
  async terminateLease(
    @CurrentUser('id') landlordId: string,
    @Param('id', ParseUUIDPipe) leaseId: string,
  ) {
    return this.leasesService.terminateLease(landlordId, leaseId);
  }
}
