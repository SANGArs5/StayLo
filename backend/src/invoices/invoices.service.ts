import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { UploadPaymentSlipDto } from './dto/upload-payment-slip.dto';
import { VerifyPaymentDto } from './dto/verify-payment.dto';
import { Prisma } from '@prisma/client';

@Injectable()
export class InvoicesService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Landlord: Issue a new invoice.
   * Recalculates total_amount on the server for strict financial integrity.
   */
  async createInvoice(landlordId: string, dto: CreateInvoiceDto) {
    // 1. Verify lease belongs to landlord and is active
    const lease = await this.prisma.lease.findUnique({
      where: { id: dto.lease_id },
      include: {
        room: true,
        renter: true,
      },
    });

    if (!lease) {
      throw new NotFoundException('Lease not found');
    }

    if (lease.landlordId !== landlordId) {
      throw new ForbiddenException('You can only issue invoices for your own properties');
    }

    if (lease.status !== 'ACTIVE') {
      throw new BadRequestException('Cannot issue an invoice for an inactive or terminated lease');
    }

    // 2. Strict financial integrity: NEVER trust client totals. Recalculate server-side.
    const roomRent = Math.max(0, Number(dto.room_rent || 0));
    const waterFee = Math.max(0, Number(dto.water_fee || 0));
    const electricityFee = Math.max(0, Number(dto.electricity_fee || 0));
    const garbageFee = Math.max(0, Number(dto.garbage_fee || 0));
    const motorParkingFee = Math.max(0, Number(dto.motor_parking_fee || 0));
    const bikeParkingFee = Math.max(0, Number(dto.bike_parking_fee || 0));
    const carParkingFee = Math.max(0, Number(dto.car_parking_fee || 0));
    const otherCharges = Math.max(0, Number(dto.other_charges || 0));

    const totalAmount = parseFloat(
      (
        roomRent +
        waterFee +
        electricityFee +
        garbageFee +
        motorParkingFee +
        bikeParkingFee +
        carParkingFee +
        otherCharges
      ).toFixed(2),
    );

    // 3. Generate unique human-readable invoice code (e.g. INV-1048)
    const count = await this.prisma.invoice.count();
    let invoiceCode = `INV-${1000 + count + 1}`;
    const codeExists = await this.prisma.invoice.findUnique({
      where: { invoiceCode },
    });
    if (codeExists) {
      invoiceCode = `INV-${1000 + count + 1}-${Math.floor(100 + Math.random() * 900)}`;
    }

    const issueDate = new Date(dto.issue_date);
    const dueDate = new Date(dto.due_date);

    if (isNaN(issueDate.getTime()) || isNaN(dueDate.getTime())) {
      throw new BadRequestException('Invalid issue_date or due_date format');
    }

    if (dueDate < issueDate) {
      throw new BadRequestException('Due date must be on or after the issue date');
    }

    // 4. Create the invoice record
    const invoice = await this.prisma.invoice.create({
      data: {
        invoiceCode,
        leaseId: lease.id,
        landlordId,
        renterId: lease.renterId,
        billingMonth: dto.billing_month,
        billingYear: dto.billing_year,
        issueDate,
        dueDate,
        roomRent: new Prisma.Decimal(roomRent),
        waterFee: new Prisma.Decimal(waterFee),
        electricityFee: new Prisma.Decimal(electricityFee),
        garbageFee: new Prisma.Decimal(garbageFee),
        motorParkingFee: new Prisma.Decimal(motorParkingFee),
        bikeParkingFee: new Prisma.Decimal(bikeParkingFee),
        carParkingFee: new Prisma.Decimal(carParkingFee),
        otherCharges: new Prisma.Decimal(otherCharges),
        totalAmount: new Prisma.Decimal(totalAmount),
        abaAccountName: dto.aba_account_name || 'Sang Tey',
        abaAccountNumber: dto.aba_account_number || '007 810 875',
        khqrImageUrl: dto.khqr_image_url || null,
        requirePaymentReceipt:
          dto.require_payment_receipt !== undefined
            ? dto.require_payment_receipt
            : true,
        status: 'PENDING',
      },
      include: {
        lease: {
          include: {
            room: true,
          },
        },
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

    return invoice;
  }

  /**
   * Find invoices with role-based filtering and financial summaries.
   */
  async findAll(user: { id: string; role: string }, statusFilter?: string) {
    const isLandlord = user.role === 'LANDLORD';
    const where: Prisma.InvoiceWhereInput = isLandlord
      ? { landlordId: user.id }
      : { renterId: user.id };

    if (statusFilter && statusFilter !== 'ALL') {
      const normalizedStatus = statusFilter.toUpperCase();
      if (['PENDING', 'PAID', 'REJECTED'].includes(normalizedStatus)) {
        where.status = normalizedStatus as 'PENDING' | 'PAID' | 'REJECTED';
      }
    }

    // Retrieve invoices
    const invoices = await this.prisma.invoice.findMany({
      where,
      orderBy: { createdAt: 'desc' },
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
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
        paymentSlips: {
          orderBy: { createdAt: 'desc' },
        },
      },
    });

    // Compute summaries based on all records for this user (independent of current status filter)
    const allUserInvoices = await this.prisma.invoice.findMany({
      where: isLandlord ? { landlordId: user.id } : { renterId: user.id },
      select: {
        status: true,
        totalAmount: true,
      },
    });

    let collectedTotal = 0;
    let outstandingTotal = 0;
    let pendingCount = 0;
    let paidCount = 0;
    let rejectedCount = 0;

    for (const inv of allUserInvoices) {
      const amt = Number(inv.totalAmount);
      if (inv.status === 'PAID') {
        collectedTotal += amt;
        paidCount++;
      } else if (inv.status === 'PENDING') {
        outstandingTotal += amt;
        pendingCount++;
      } else if (inv.status === 'REJECTED') {
        rejectedCount++;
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
      invoices,
      summary: {
        collected_total: parseFloat(collectedTotal.toFixed(2)),
        outstanding_total: parseFloat(outstandingTotal.toFixed(2)),
        pending_count: pendingCount,
        paid_count: paidCount,
        rejected_count: rejectedCount,
        total_count: allUserInvoices.length,
        pending_slips_count: pendingSlipsCount,
      },
    };
  }

  /**
   * Find single invoice with strict IDOR ownership enforcement.
   */
  async findOne(id: string, user: { id: string; role: string }) {
    const invoice = await this.prisma.invoice.findUnique({
      where: { id },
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
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
        renter: {
          select: {
            id: true,
            fullName: true,
            username: true,
            phoneNumber: true,
            email: true,
          },
        },
        paymentSlips: {
          orderBy: { createdAt: 'desc' },
        },
      },
    });

    if (!invoice) {
      throw new NotFoundException('Invoice not found');
    }

    // IDOR protection: only landlord or renter of this invoice can view
    if (invoice.landlordId !== user.id && invoice.renterId !== user.id) {
      throw new ForbiddenException('You do not have permission to view this invoice');
    }

    return invoice;
  }

  /**
   * Renter: Upload a payment receipt slip for an invoice.
   */
  async uploadPaymentSlip(
    invoiceId: string,
    renterId: string,
    dto: UploadPaymentSlipDto,
  ) {
    const invoice = await this.prisma.invoice.findUnique({
      where: { id: invoiceId },
    });

    if (!invoice) {
      throw new NotFoundException('Invoice not found');
    }

    // IDOR protection: only the designated renter can upload slips
    if (invoice.renterId !== renterId) {
      throw new ForbiddenException('You can only upload payment slips for your own invoices');
    }

    if (invoice.status === 'PAID') {
      throw new BadRequestException('This invoice has already been paid and verified');
    }

    const slip = await this.prisma.paymentSlip.create({
      data: {
        invoiceId,
        renterId,
        receiptImageUrl: dto.receipt_image_url,
        status: 'PENDING_REVIEW',
      },
    });

    return {
      message: 'Payment receipt uploaded successfully and is awaiting landlord verification',
      paymentSlip: slip,
    };
  }

  /**
   * Landlord: Verify payment slip and update invoice atomically.
   */
  async verifyPayment(
    invoiceId: string,
    landlordId: string,
    dto: VerifyPaymentDto,
  ) {
    const invoice = await this.prisma.invoice.findUnique({
      where: { id: invoiceId },
      include: {
        paymentSlips: {
          orderBy: { createdAt: 'desc' },
          take: 1,
        },
      },
    });

    if (!invoice) {
      throw new NotFoundException('Invoice not found');
    }

    // IDOR protection: only the owning landlord can verify
    if (invoice.landlordId !== landlordId) {
      throw new ForbiddenException('You can only verify payments for your own properties');
    }

    const isApproval =
      dto.status === 'PAID' ||
      dto.action === 'APPROVE' ||
      dto.status === 'APPROVE';
    const targetStatus = isApproval ? 'PAID' : 'REJECTED';
    const targetSlipStatus = isApproval ? 'APPROVED' : 'REJECTED';

    // Atomic transaction updating both payment slip and invoice
    return this.prisma.$transaction(async (tx) => {
      // 1. If there's an existing payment slip, update its review status
      if (invoice.paymentSlips.length > 0) {
        const latestSlip = invoice.paymentSlips[0];
        await tx.paymentSlip.update({
          where: { id: latestSlip.id },
          data: {
            status: targetSlipStatus,
            rejectionReason:
              targetStatus === 'REJECTED'
                ? dto.rejection_reason || 'Payment receipt rejected by landlord'
                : null,
            reviewedById: landlordId,
            reviewedAt: new Date(),
          },
        });
      }

      // 2. Update invoice status
      const updatedInvoice = await tx.invoice.update({
        where: { id: invoiceId },
        data: {
          status: targetStatus,
        },
        include: {
          lease: {
            include: {
              room: true,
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
          paymentSlips: {
            orderBy: { createdAt: 'desc' },
          },
        },
      });

      return updatedInvoice;
    });
  }
}
