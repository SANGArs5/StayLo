import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
  Logger,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateRoomDto } from './dto/create-room.dto';
import { UpdateRoomDto } from './dto/update-room.dto';
import { Prisma } from '@prisma/client';

@Injectable()
export class RoomsService {
  private readonly logger = new Logger(RoomsService.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Returns all rooms owned by the authenticated landlord,
   * plus computed summary counts (Total, Available, Occupied, Maintenance).
   */
  async findAllForLandlord(landlordId: string) {
    const [rooms, total, available, occupied, maintenance] = await Promise.all([
      this.prisma.room.findMany({
        where: { landlordId },
        include: {
          leases: {
            where: { status: 'ACTIVE' },
            include: {
              renter: {
                select: {
                  id: true,
                  fullName: true,
                  username: true,
                  phoneNumber: true,
                },
              },
            },
          },
        },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.room.count({ where: { landlordId } }),
      this.prisma.room.count({ where: { landlordId, status: 'AVAILABLE' } }),
      this.prisma.room.count({ where: { landlordId, status: 'OCCUPIED' } }),
      this.prisma.room.count({ where: { landlordId, status: 'MAINTENANCE' } }),
    ]);

    const formattedRooms = rooms.map((room) => {
      const activeLease = room.leases[0];
      const renterName = activeLease?.renter?.fullName
        ? activeLease.renter.fullName
        : room.status === 'AVAILABLE'
        ? 'No renter'
        : room.status === 'MAINTENANCE'
        ? 'Maintenance'
        : 'Vacant';

      return {
        id: room.id,
        room_number: room.roomNumber,
        number: room.roomNumber,
        building_name: room.buildingName,
        building: room.buildingName,
        property_address: room.propertyAddress,
        monthly_rent: Number(room.monthlyRent),
        price: Number(room.monthlyRent).toFixed(0),
        status: room.status,
        image_url: room.imageUrl,
        imageUrl: room.imageUrl,
        renter: renterName,
        renter_id: activeLease?.renter?.id || null,
        active_lease_id: activeLease?.id || null,
        created_at: room.createdAt,
      };
    });

    return {
      rooms: formattedRooms,
      summary: {
        total,
        available,
        occupied,
        maintenance,
      },
    };
  }

  /**
   * Creates a new room owned by the authenticated landlord.
   */
  async createRoom(landlordId: string, dto: CreateRoomDto) {
    const room = await this.prisma.room.create({
      data: {
        landlordId,
        roomNumber: dto.room_number.trim(),
        buildingName: dto.building_name.trim(),
        propertyAddress: dto.property_address?.trim() || null,
        monthlyRent: new Prisma.Decimal(dto.monthly_rent),
        status: dto.status || 'AVAILABLE',
        imageUrl: dto.image_url?.trim() || null,
      },
    });

    return {
      id: room.id,
      room_number: room.roomNumber,
      number: room.roomNumber,
      building_name: room.buildingName,
      building: room.buildingName,
      property_address: room.propertyAddress,
      monthly_rent: Number(room.monthlyRent),
      price: Number(room.monthlyRent).toFixed(0),
      status: room.status,
      image_url: room.imageUrl,
      imageUrl: room.imageUrl,
      renter: 'No renter',
      created_at: room.createdAt,
    };
  }

  /**
   * Updates an existing room, enforcing landlord ownership (IDOR prevention).
   */
  async updateRoom(landlordId: string, roomId: string, dto: UpdateRoomDto) {
    const existing = await this.prisma.room.findUnique({
      where: { id: roomId },
    });

    if (!existing) {
      throw new NotFoundException('Room not found');
    }

    if (existing.landlordId !== landlordId) {
      throw new ForbiddenException(
        'Access denied: You do not have permission to manage this room',
      );
    }

    const updated = await this.prisma.room.update({
      where: { id: roomId },
      data: {
        ...(dto.room_number && { roomNumber: dto.room_number.trim() }),
        ...(dto.building_name && { buildingName: dto.building_name.trim() }),
        ...(dto.property_address !== undefined && {
          propertyAddress: dto.property_address?.trim() || null,
        }),
        ...(dto.monthly_rent !== undefined && {
          monthlyRent: new Prisma.Decimal(dto.monthly_rent),
        }),
        ...(dto.status && { status: dto.status }),
        ...(dto.image_url !== undefined && {
          imageUrl: dto.image_url?.trim() || null,
        }),
      },
    });

    return {
      id: updated.id,
      room_number: updated.roomNumber,
      number: updated.roomNumber,
      building_name: updated.buildingName,
      building: updated.buildingName,
      property_address: updated.propertyAddress,
      monthly_rent: Number(updated.monthlyRent),
      price: Number(updated.monthlyRent).toFixed(0),
      status: updated.status,
      image_url: updated.imageUrl,
      imageUrl: updated.imageUrl,
      created_at: updated.createdAt,
    };
  }

  /**
   * Deletes a room, enforcing landlord ownership (IDOR prevention).
   */
  async deleteRoom(landlordId: string, roomId: string) {
    const existing = await this.prisma.room.findUnique({
      where: { id: roomId },
      include: {
        leases: {
          where: { status: 'ACTIVE' },
        },
      },
    });

    if (!existing) {
      throw new NotFoundException('Room not found');
    }

    if (existing.landlordId !== landlordId) {
      throw new ForbiddenException(
        'Access denied: You do not have permission to delete this room',
      );
    }

    if (existing.leases.length > 0) {
      throw new BadRequestException(
        'Cannot delete room with an active lease agreement. Please terminate the lease first.',
      );
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.paymentSlip.deleteMany({
        where: { invoice: { lease: { roomId } } },
      });
      await tx.invoice.deleteMany({
        where: { lease: { roomId } },
      });
      await tx.maintenanceTicket.deleteMany({ where: { roomId } });
      await tx.lease.deleteMany({ where: { roomId } });
      await tx.room.delete({ where: { id: roomId } });
    });

    return {
      success: true,
      message: `Room ${existing.roomNumber} deleted successfully`,
    };
  }
}
