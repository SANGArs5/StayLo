import { Controller, Get, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { DashboardService } from './dashboard.service';

@Controller('dashboard')
@UseGuards(JwtAuthGuard, RolesGuard)
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  /**
   * Landlord Overview: Returns aggregated property, financial, and action metrics
   */
  @Get('landlord')
  @Roles('LANDLORD')
  async getLandlordDashboard(@CurrentUser('id') landlordId: string) {
    return this.dashboardService.getLandlordDashboard(landlordId);
  }

  /**
   * Renter Home: Returns active lease, next payment, and latest maintenance ticket
   */
  @Get('renter')
  @Roles('RENTER')
  async getRenterDashboard(@CurrentUser('id') renterId: string) {
    return this.dashboardService.getRenterDashboard(renterId);
  }
}
