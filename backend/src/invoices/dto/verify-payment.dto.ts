import { IsIn, IsOptional, IsString } from 'class-validator';

export class VerifyPaymentDto {
  @IsOptional()
  @IsIn(['PAID', 'REJECTED', 'APPROVE', 'REJECT'], {
    message: 'status must be PAID or REJECTED (or action APPROVE or REJECT)',
  })
  status?: 'PAID' | 'REJECTED' | 'APPROVE' | 'REJECT';

  @IsOptional()
  @IsIn(['APPROVE', 'REJECT'])
  action?: 'APPROVE' | 'REJECT';

  @IsOptional()
  @IsString()
  rejection_reason?: string;
}
