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
import { MaintenanceService } from './maintenance.service';
import { CreateTicketDto } from './dto/create-ticket.dto';
import { UpdateTicketStatusDto } from './dto/update-ticket-status.dto';

@Controller('maintenance')
@UseGuards(JwtAuthGuard, RolesGuard)
export class MaintenanceController {
  constructor(private readonly maintenanceService: MaintenanceService) {}

  /**
   * Renter: Submit a new maintenance ticket
   */
  @Post()
  @Roles('RENTER')
  async createTicket(
    @CurrentUser('id') renterId: string,
    @Body() dto: CreateTicketDto,
  ) {
    return this.maintenanceService.createTicket(renterId, dto);
  }

  /**
   * Get maintenance tickets for current user (Landlord or Renter)
   * Supports filtering by status ('ALL', 'OPEN', 'IN_PROGRESS', 'RESOLVED')
   */
  @Get()
  async getTickets(
    @CurrentUser() user: { id: string; role: string },
    @Query('status') status?: string,
  ) {
    return this.maintenanceService.findAll(user, status);
  }

  /**
   * Get single ticket by ID with IDOR validation
   */
  @Get(':id')
  async getTicket(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { id: string; role: string },
  ) {
    return this.maintenanceService.findOne(id, user);
  }

  /**
   * Landlord: Update ticket status ('OPEN' -> 'IN_PROGRESS' -> 'RESOLVED')
   */
  @Patch(':id/status')
  @Roles('LANDLORD')
  async updateStatus(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser('id') landlordId: string,
    @Body() dto: UpdateTicketStatusDto,
  ) {
    return this.maintenanceService.updateStatus(id, landlordId, dto);
  }
}
