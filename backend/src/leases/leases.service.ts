import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
  Logger,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateLeaseDto } from './dto/create-lease.dto';
import { Prisma } from '@prisma/client';

@Injectable()
export class LeasesService {
  private readonly logger = new Logger(LeasesService.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Returns leases for the authenticated landlord,
   * optionally filtered by status ('ALL', 'ACTIVE', 'TERMINATED').
   */
  async findAllForLandlord(
    landlordId: string,
    status?: 'ALL' | 'ACTIVE' | 'TERMINATED',
  ) {
    const whereClause: Prisma.LeaseWhereInput = {
      landlordId,
      ...(status && status !== 'ALL' ? { status } : {}),
    };

    const leases = await this.prisma.lease.findMany({
      where: whereClause,
      include: {
        room: true,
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
      orderBy: { createdAt: 'desc' },
    });

    return leases.map((l) => ({
      id: l.id,
      room_id: l.roomId,
      roomId: l.roomId,
      room: l.room.roomNumber,
      room_number: l.room.roomNumber,
      roomNumber: l.room.roomNumber,
      building: l.room.buildingName,
      building_name: l.room.buildingName,
      buildingName: l.room.buildingName,
      property_address: l.room.propertyAddress,
      propertyAddress: l.room.propertyAddress,
      room_image: l.room.imageUrl,
      roomImage: l.room.imageUrl,
      imageUrl: l.room.imageUrl,
      renter_id: l.renterId,
      renterId: l.renterId,
      renter: l.renter.fullName,
      renter_username: l.renter.username,
      renter_phone: l.renter.phoneNumber,
      renter_email: l.renter.email,
      monthly_rent: Number(l.monthlyRentSnapshot),
      monthlyRent: Number(l.monthlyRentSnapshot),
      monthly_rent_snapshot: Number(l.monthlyRentSnapshot),
      monthlyRentSnapshot: Number(l.monthlyRentSnapshot),
      price: Number(l.monthlyRentSnapshot).toFixed(0),
      payment_due_day: l.paymentDueDay,
      paymentDueDay: l.paymentDueDay,
      start_date: l.startDate,
      startDate: l.startDate,
      end_date: l.endDate,
      endDate: l.endDate,
      status: l.status,
      created_at: l.createdAt,
      createdAt: l.createdAt,
    }));
  }

  /**
   * Returns the authenticated renter's currently active lease,
   * including room, property address, monthly rent snapshot, and landlord details.
   */
  async findActiveForRenter(renterId: string) {
    const lease = await this.prisma.lease.findFirst({
      where: {
        renterId,
        status: 'ACTIVE',
      },
      include: {
        room: true,
        landlord: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!lease) {
      return { lease: null };
    }

    return {
      lease: {
        id: lease.id,
        room_id: lease.roomId,
        roomId: lease.roomId,
        room: lease.room.roomNumber,
        room_number: lease.room.roomNumber,
        roomNumber: lease.room.roomNumber,
        building: lease.room.buildingName,
        building_name: lease.room.buildingName,
        buildingName: lease.room.buildingName,
        property_address: lease.room.propertyAddress,
        propertyAddress: lease.room.propertyAddress,
        room_image: lease.room.imageUrl,
        roomImage: lease.room.imageUrl,
        imageUrl: lease.room.imageUrl,
        landlord_id: lease.landlordId,
        landlordId: lease.landlordId,
        landlord: lease.landlord.fullName,
        landlord_name: lease.landlord.fullName,
        landlordName: lease.landlord.fullName,
        landlord_phone: lease.landlord.phoneNumber,
        landlordPhone: lease.landlord.phoneNumber,
        landlord_email: lease.landlord.email,
        landlordEmail: lease.landlord.email,
        monthly_rent: Number(lease.monthlyRentSnapshot),
        monthlyRent: Number(lease.monthlyRentSnapshot),
        monthly_rent_snapshot: Number(lease.monthlyRentSnapshot),
        monthlyRentSnapshot: Number(lease.monthlyRentSnapshot),
        rent: `\$${Number(lease.monthlyRentSnapshot).toFixed(2)}`,
        payment_due_day: lease.paymentDueDay,
        paymentDueDay: lease.paymentDueDay,
        start_date: lease.startDate,
        startDate: lease.startDate,
        end_date: lease.endDate,
        endDate: lease.endDate,
        status: lease.status,
        created_at: lease.createdAt,
        createdAt: lease.createdAt,
      },
    };
  }

  /**
   * Look up registered renter accounts for assigning new leases.
   * Never leaks passwords or token hashes; selects only safe identity fields.
   */
  async lookupRenters(query?: string) {
    const trimmed = query?.trim();
    const renters = await this.prisma.user.findMany({
      where: {
        role: 'RENTER',
        isActive: true,
        ...(trimmed
          ? {
              OR: [
                { fullName: { contains: trimmed, mode: 'insensitive' } },
                { username: { contains: trimmed, mode: 'insensitive' } },
                { phoneNumber: { contains: trimmed, mode: 'insensitive' } },
                { email: { contains: trimmed, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      select: {
        id: true,
        fullName: true,
        username: true,
        phoneNumber: true,
        email: true,
      },
      take: 25,
      orderBy: { fullName: 'asc' },
    });

    return renters.map((r) => ({
      id: r.id,
      full_name: r.fullName,
      username: r.username,
      phone_number: r.phoneNumber,
      email: r.email,
    }));
  }

  /**
   * Creates a new lease inside an atomic Prisma transaction:
   * 1. Validates start and end dates.
   * 2. Verifies room ownership and AVAILABLE status.
   * 3. Verifies renter account.
   * 4. Creates lease record.
   * 5. Updates room status to OCCUPIED.
   */
  async createLease(landlordId: string, dto: CreateLeaseDto) {
    const startDate = new Date(dto.start_date);
    if (isNaN(startDate.getTime())) {
      throw new BadRequestException('Invalid start_date format');
    }

    let endDate: Date | null = null;
    if (dto.end_date) {
      endDate = new Date(dto.end_date);
      if (isNaN(endDate.getTime())) {
        throw new BadRequestException('Invalid end_date format');
      }
      if (endDate <= startDate) {
        throw new BadRequestException('Lease end date must be after start date');
      }
    }

    // 1. Verify Room
    const room = await this.prisma.room.findUnique({
      where: { id: dto.room_id },
    });

    if (!room) {
      throw new NotFoundException('Room not found');
    }

    if (room.landlordId !== landlordId) {
      throw new ForbiddenException(
        'Access denied: You do not own this room',
      );
    }

    if (room.status !== 'AVAILABLE') {
      throw new BadRequestException(
        `Room ${room.roomNumber} is currently ${room.status} and cannot be assigned to a new lease.`,
      );
    }

    // 2. Verify Renter
    const renter = await this.prisma.user.findUnique({
      where: { id: dto.renter_id },
    });

    if (!renter || renter.role !== 'RENTER' || !renter.isActive) {
      throw new BadRequestException(
        'Selected user is not a valid active renter account',
      );
    }

    const rentAmount = dto.monthly_rent
      ? new Prisma.Decimal(dto.monthly_rent)
      : room.monthlyRent;

    // 3. Atomic Transaction
    const newLease = await this.prisma.$transaction(async (tx) => {
      const created = await tx.lease.create({
        data: {
          roomId: room.id,
          landlordId,
          renterId: renter.id,
          startDate,
          endDate,
          monthlyRentSnapshot: rentAmount,
          paymentDueDay: dto.payment_due_day || 5,
          status: 'ACTIVE',
        },
        include: {
          room: true,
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

      await tx.room.update({
        where: { id: room.id },
        data: { status: 'OCCUPIED' },
      });

      return created;
    });

    this.logger.log(
      `Landlord ${landlordId} assigned Room ${room.roomNumber} to ${renter.fullName} (Lease ID: ${newLease.id})`,
    );

    return {
      id: newLease.id,
      room_id: newLease.roomId,
      roomId: newLease.roomId,
      room: newLease.room.roomNumber,
      room_number: newLease.room.roomNumber,
      roomNumber: newLease.room.roomNumber,
      building: newLease.room.buildingName,
      building_name: newLease.room.buildingName,
      buildingName: newLease.room.buildingName,
      property_address: newLease.room.propertyAddress,
      propertyAddress: newLease.room.propertyAddress,
      room_image: newLease.room.imageUrl,
      roomImage: newLease.room.imageUrl,
      imageUrl: newLease.room.imageUrl,
      renter_id: newLease.renterId,
      renterId: newLease.renterId,
      renter: newLease.renter.fullName,
      renter_username: newLease.renter.username,
      renter_phone: newLease.renter.phoneNumber,
      renter_email: newLease.renter.email,
      monthly_rent: Number(newLease.monthlyRentSnapshot),
      monthlyRent: Number(newLease.monthlyRentSnapshot),
      monthly_rent_snapshot: Number(newLease.monthlyRentSnapshot),
      monthlyRentSnapshot: Number(newLease.monthlyRentSnapshot),
      price: Number(newLease.monthlyRentSnapshot).toFixed(0),
      payment_due_day: newLease.paymentDueDay,
      paymentDueDay: newLease.paymentDueDay,
      start_date: newLease.startDate,
      startDate: newLease.startDate,
      end_date: newLease.endDate,
      endDate: newLease.endDate,
      status: newLease.status,
      created_at: newLease.createdAt,
      createdAt: newLease.createdAt,
    };
  }

  /**
   * Terminates an active lease inside an atomic Prisma transaction:
   * 1. Verifies ownership and existence.
   * 2. Sets lease status to TERMINATED.
   * 3. Sets room status to AVAILABLE.
   */
  async terminateLease(landlordId: string, leaseId: string) {
    const existing = await this.prisma.lease.findUnique({
      where: { id: leaseId },
      include: { room: true },
    });

    if (!existing) {
      throw new NotFoundException('Lease not found');
    }

    if (existing.landlordId !== landlordId) {
      throw new ForbiddenException(
        'Access denied: You do not have permission to manage this lease',
      );
    }

    if (existing.status === 'TERMINATED') {
      return {
        id: existing.id,
        status: existing.status,
        message: 'Lease is already terminated',
      };
    }

    const terminated = await this.prisma.$transaction(async (tx) => {
      const updateData: Prisma.LeaseUpdateInput = {
        status: 'TERMINATED',
      };
      if (!existing.endDate) {
        updateData.endDate = new Date();
      }

      const lease = await tx.lease.update({
        where: { id: leaseId },
        data: updateData,
      });

      await tx.room.update({
        where: { id: existing.roomId },
        data: { status: 'AVAILABLE' },
      });

      return lease;
    });

    this.logger.log(
      `Terminated lease ${leaseId} for room ${existing.room.roomNumber}. Room marked AVAILABLE.`,
    );

    return {
      id: terminated.id,
      status: terminated.status,
      message: 'Lease terminated successfully and room returned to AVAILABLE status',
    };
  }
}
