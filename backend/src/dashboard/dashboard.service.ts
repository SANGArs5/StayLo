import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class DashboardService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Landlord Dashboard: Returns real-time aggregated metrics from PostgreSQL.
   */
  async getLandlordDashboard(landlordId: string) {
    const landlord = await this.prisma.user.findUnique({
      where: { id: landlordId },
      select: {
        id: true,
        fullName: true,
        username: true,
        email: true,
        phoneNumber: true,
        role: true,
      },
    });

    if (!landlord) {
      throw new NotFoundException('Landlord profile not found');
    }

    // 1. Room occupancy counts
    const [totalRooms, availableRooms, occupiedRooms, maintenanceRooms] =
      await Promise.all([
        this.prisma.room.count({ where: { landlordId } }),
        this.prisma.room.count({ where: { landlordId, status: 'AVAILABLE' } }),
        this.prisma.room.count({ where: { landlordId, status: 'OCCUPIED' } }),
        this.prisma.room.count({
          where: { landlordId, status: 'MAINTENANCE' },
        }),
      ]);

    // 2. Active leases
    const activeLeases = await this.prisma.lease.findMany({
      where: { landlordId, status: 'ACTIVE' },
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

    // 3. Expected rent revenue from active leases
    let expectedRevenue = 0;
    for (const l of activeLeases) {
      expectedRevenue += Number(l.monthlyRentSnapshot);
    }

    // 4. Invoices metrics
    const invoices = await this.prisma.invoice.findMany({
      where: { landlordId },
      select: {
        status: true,
        totalAmount: true,
      },
    });

    let collectedAmount = 0;
    let outstandingAmount = 0;
    let awaitingPaymentCount = 0;

    for (const inv of invoices) {
      const amt = Number(inv.totalAmount);
      if (inv.status === 'PAID') {
        collectedAmount += amt;
      } else if (inv.status === 'PENDING') {
        outstandingAmount += amt;
        awaitingPaymentCount++;
      }
    }

    // Fallback: If no invoices have been generated yet, expected revenue equals sum of active leases
    if (expectedRevenue === 0 && collectedAmount + outstandingAmount > 0) {
      expectedRevenue = collectedAmount + outstandingAmount;
    }

    const paidPercentage =
      expectedRevenue > 0
        ? Math.min(100, Math.round((collectedAmount / expectedRevenue) * 100))
        : collectedAmount > 0
          ? 100
          : 0;

    // 5. Maintenance counts
    const openMaintenanceCount = await this.prisma.maintenanceTicket.count({
      where: { landlordId, status: 'OPEN' },
    });

    // 6. Pending payment slips to review
    const pendingSlipsCount = await this.prisma.paymentSlip.count({
      where: {
        invoice: { landlordId },
        status: 'PENDING_REVIEW',
      },
    });

    return {
      profile: landlord,
      financial: {
        expected_monthly: parseFloat(expectedRevenue.toFixed(2)),
        collected: parseFloat(collectedAmount.toFixed(2)),
        outstanding: parseFloat(outstandingAmount.toFixed(2)),
        paid_percentage: paidPercentage,
      },
      rooms: {
        total: totalRooms,
        available: availableRooms,
        occupied: occupiedRooms,
        maintenance: maintenanceRooms,
      },
      leases: {
        active_count: activeLeases.length,
      },
      invoices: {
        awaiting_payment_count: awaitingPaymentCount,
        total_invoices_count: invoices.length,
      },
      maintenance: {
        open_count: openMaintenanceCount,
      },
      payment_slips: {
        pending_review_count: pendingSlipsCount,
      },
    };
  }

  /**
   * Renter Dashboard: Returns active lease details, next payment, and latest maintenance update.
   */
  async getRenterDashboard(renterId: string) {
    const renter = await this.prisma.user.findUnique({
      where: { id: renterId },
      select: {
        id: true,
        fullName: true,
        username: true,
        email: true,
        phoneNumber: true,
        role: true,
      },
    });

    if (!renter) {
      throw new NotFoundException('Renter profile not found');
    }

    // 1. Active lease & room
    const activeLease = await this.prisma.lease.findFirst({
      where: { renterId, status: 'ACTIVE' },
      orderBy: { createdAt: 'desc' },
      include: {
        room: true,
        landlord: {
          select: {
            id: true,
            fullName: true,
            phoneNumber: true,
            email: true,
          },
        },
      },
    });

    // 2. Next unpaid invoice
    const nextInvoice = await this.prisma.invoice.findFirst({
      where: { renterId, status: 'PENDING' },
      orderBy: { dueDate: 'asc' },
      include: {
        lease: {
          include: {
            room: true,
          },
        },
        landlord: {
          select: {
            id: true,
            fullName: true,
            phoneNumber: true,
          },
        },
      },
    });

    // 3. Outstanding balance (sum of all pending invoices)
    const pendingInvoices = await this.prisma.invoice.findMany({
      where: { renterId, status: 'PENDING' },
      select: { totalAmount: true },
    });

    let outstandingBalance = 0;
    for (const inv of pendingInvoices) {
      outstandingBalance += Number(inv.totalAmount);
    }

    // 4. Latest maintenance ticket
    const latestMaintenance = await this.prisma.maintenanceTicket.findFirst({
      where: { renterId },
      orderBy: { createdAt: 'desc' },
      include: {
        room: true,
      },
    });

    return {
      profile: {
        ...renter,
        room_number: activeLease ? activeLease.room.roomNumber : null,
      },
      lease: activeLease
        ? {
            id: activeLease.id,
            room: activeLease.room.roomNumber,
            room_number: activeLease.room.roomNumber,
            building: activeLease.room.buildingName,
            building_name: activeLease.room.buildingName,
            property_address: activeLease.room.propertyAddress,
            monthly_rent: Number(activeLease.monthlyRentSnapshot),
            start_date: activeLease.startDate,
            end_date: activeLease.endDate,
            payment_due_day: activeLease.paymentDueDay,
            landlord_name: activeLease.landlord.fullName,
            landlord_phone: activeLease.landlord.phoneNumber,
            status: activeLease.status,
          }
        : null,
      next_payment: nextInvoice
        ? {
            id: nextInvoice.id,
            invoice_code: nextInvoice.invoiceCode,
            amount: Number(nextInvoice.totalAmount),
            due_date: nextInvoice.dueDate,
            billing_month: nextInvoice.billingMonth,
            billing_year: nextInvoice.billingYear,
            status: nextInvoice.status,
            room:
              nextInvoice.lease?.room.roomNumber ||
              (activeLease ? activeLease.room.roomNumber : 'Room'),
            aba_account_name: nextInvoice.abaAccountName,
            aba_account_number: nextInvoice.abaAccountNumber,
          }
        : null,
      outstanding_balance: parseFloat(outstandingBalance.toFixed(2)),
      latest_maintenance: latestMaintenance
        ? {
            id: latestMaintenance.id,
            ticket_code: latestMaintenance.ticketCode,
            title: latestMaintenance.title,
            status: latestMaintenance.status,
            urgency: latestMaintenance.urgency,
            created_at: latestMaintenance.createdAt,
            room: latestMaintenance.room.roomNumber,
          }
        : null,
    };
  }
}
