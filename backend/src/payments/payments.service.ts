import {
  Injectable,
  NotFoundException,
  ForbiddenException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { VerifySlipDto } from './dto/verify-slip.dto';

@Injectable()
export class PaymentsService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Landlord: Get payment slips for review
   */
  async getPaymentSlips(landlordId: string, status?: string) {
    const where: any = {
      invoice: {
        landlordId,
      },
    };

    if (status && status !== 'ALL') {
      where.status = status;
    }

    const slips = await this.prisma.paymentSlip.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      include: {
        invoice: {
          include: {
            lease: {
              include: {
                room: true,
              },
            },
          },
        },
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

    return slips;
  }

  /**
   * Landlord: Verify payment slip directly by slip ID
   */
  async verifySlip(slipId: string, landlordId: string, dto: VerifySlipDto) {
    const slip = await this.prisma.paymentSlip.findUnique({
      where: { id: slipId },
      include: {
        invoice: true,
      },
    });

    if (!slip) {
      throw new NotFoundException('Payment slip not found');
    }

    if (slip.invoice.landlordId !== landlordId) {
      throw new ForbiddenException('You can only verify payment slips for your own properties');
    }

    const isApproved = dto.status === 'APPROVED';

    return this.prisma.$transaction(async (tx) => {
      const updatedSlip = await tx.paymentSlip.update({
        where: { id: slipId },
        data: {
          status: dto.status,
          rejectionReason: !isApproved
            ? dto.rejection_reason || 'Payment receipt rejected by landlord'
            : null,
          reviewedById: landlordId,
          reviewedAt: new Date(),
        },
      });

      await tx.invoice.update({
        where: { id: slip.invoiceId },
        data: {
          status: isApproved ? 'PAID' : 'REJECTED',
        },
      });

      return updatedSlip;
    });
  }

  /**
   * Get payments summary for user (Landlord or Renter)
   */
  async getSummary(user: { id: string; role: string }) {
    const isLandlord = user.role === 'LANDLORD';
    const where = isLandlord ? { landlordId: user.id } : { renterId: user.id };

    const invoices = await this.prisma.invoice.findMany({
      where,
      select: {
        status: true,
        totalAmount: true,
      },
    });

    let collectedTotal = 0;
    let outstandingTotal = 0;

    for (const inv of invoices) {
      const amt = Number(inv.totalAmount);
      if (inv.status === 'PAID') {
        collectedTotal += amt;
      } else if (inv.status === 'PENDING') {
        outstandingTotal += amt;
      }
    }

    let pendingSlipsCount = 0;
    if (isLandlord) {
      pendingSlipsCount = await this.prisma.paymentSlip.count({
        where: {
          invoice: { landlordId: user.id },
          status: 'PENDING_REVIEW',
        },
      });
    }

    return {
      collected_total: parseFloat(collectedTotal.toFixed(2)),
      outstanding_total: parseFloat(outstandingTotal.toFixed(2)),
      pending_slips_count: pendingSlipsCount,
    };
  }
}
