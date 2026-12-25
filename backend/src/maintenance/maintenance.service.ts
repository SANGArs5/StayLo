import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateTicketDto } from './dto/create-ticket.dto';
import { UpdateTicketStatusDto } from './dto/update-ticket-status.dto';
import { Prisma } from '@prisma/client';

@Injectable()
export class MaintenanceService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Renter: Submit a new maintenance ticket.
   * Strictly derives room_id, lease_id, and landlord_id from the database
   * to guarantee integrity and prevent spoofing.
   */
  async createTicket(renterId: string, dto: CreateTicketDto) {
    // 1. Verify renter has an ACTIVE lease
    const activeLease = await this.prisma.lease.findFirst({
      where: {
        renterId,
        status: 'ACTIVE',
      },
      include: {
        room: true,
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!activeLease) {
      throw new BadRequestException(
        'You must have an active lease to report a maintenance issue',
      );
    }

    // 2. Generate unique ticket code (e.g. MT-027)
    const count = await this.prisma.maintenanceTicket.count();
    let ticketCode = `MT-${String(count + 1).padStart(3, '0')}`;
    const codeExists = await this.prisma.maintenanceTicket.findUnique({
      where: { ticketCode },
    });
    if (codeExists) {
      ticketCode = `MT-${String(count + 1).padStart(3, '0')}-${Math.floor(10 + Math.random() * 90)}`;
    }

    // 3. Create ticket with derived property IDs
    const ticket = await this.prisma.maintenanceTicket.create({
      data: {
        ticketCode,
        roomId: activeLease.roomId,
        leaseId: activeLease.id,
        renterId,
        landlordId: activeLease.landlordId,
        title: dto.title.trim(),
        description: dto.description?.trim() || null,
        urgency: dto.urgency || 'MEDIUM',
        imageUrl: dto.image_url?.trim() || null,
        status: 'OPEN',
      },
      include: {
        room: true,
        lease: true,
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
      },
    });

    return ticket;
  }

  /**
   * Retrieve tickets with role-based filtering and status counts
   */
  async findAll(user: { id: string; role: string }, statusFilter?: string) {
    const isLandlord = user.role === 'LANDLORD';
    const where: Prisma.MaintenanceTicketWhereInput = isLandlord
      ? { landlordId: user.id }
      : { renterId: user.id };

    if (statusFilter && statusFilter !== 'ALL') {
      const normalizedStatus = statusFilter.toUpperCase().replace(' ', '_');
      if (['OPEN', 'IN_PROGRESS', 'RESOLVED'].includes(normalizedStatus)) {
        where.status = normalizedStatus as 'OPEN' | 'IN_PROGRESS' | 'RESOLVED';
      }
    }

    const tickets = await this.prisma.maintenanceTicket.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      include: {
        room: true,
        lease: true,
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
          },
        },
        landlord: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
          },
        },
      },
    });

    // Compute status counts across all tickets for this user
    const allUserTickets = await this.prisma.maintenanceTicket.findMany({
      where: isLandlord ? { landlordId: user.id } : { renterId: user.id },
      select: { status: true },
    });

    let openCount = 0;
    let inProgressCount = 0;
    let resolvedCount = 0;

    for (const t of allUserTickets) {
      if (t.status === 'OPEN') openCount++;
      else if (t.status === 'IN_PROGRESS') inProgressCount++;
      else if (t.status === 'RESOLVED') resolvedCount++;
    }

    return {
      tickets,
      summary: {
        open_count: openCount,
        in_progress_count: inProgressCount,
        resolved_count: resolvedCount,
        total_count: allUserTickets.length,
      },
    };
  }

  /**
   * Single ticket details with IDOR check
   */
  async findOne(id: string, user: { id: string; role: string }) {
    const ticket = await this.prisma.maintenanceTicket.findUnique({
      where: { id },
      include: {
        room: true,
        lease: true,
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
          },
        },
        landlord: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
          },
        },
      },
    });

    if (!ticket) {
      throw new NotFoundException('Maintenance ticket not found');
    }

    // IDOR protection
    if (ticket.landlordId !== user.id && ticket.renterId !== user.id) {
      throw new ForbiddenException('You do not have access to this ticket');
    }

    return ticket;
  }

  /**
   * Landlord: Update ticket status (e.g. OPEN -> IN_PROGRESS -> RESOLVED)
   */
  async updateStatus(
    id: string,
    landlordId: string,
    dto: UpdateTicketStatusDto,
  ) {
    const ticket = await this.prisma.maintenanceTicket.findUnique({
      where: { id },
    });

    if (!ticket) {
      throw new NotFoundException('Maintenance ticket not found');
    }

    // IDOR check: Landlord must own the property for this ticket
    if (ticket.landlordId !== landlordId) {
      throw new ForbiddenException(
        'You can only update maintenance tickets for your own properties',
      );
    }

    const updated = await this.prisma.maintenanceTicket.update({
      where: { id },
      data: {
        status: dto.status,
      },
      include: {
        room: true,
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
          },
        },
      },
    });

    return updated;
  }
}
