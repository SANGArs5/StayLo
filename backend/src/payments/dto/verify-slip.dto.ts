import { IsIn, IsOptional, IsString } from 'class-validator';

export class VerifySlipDto {
  @IsIn(['APPROVED', 'REJECTED'], {
    message: 'status must be APPROVED or REJECTED',
  })
  status: 'APPROVED' | 'REJECTED';

  @IsOptional()
  @IsString()
  rejection_reason?: string;
}
