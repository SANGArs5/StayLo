import { IsIn, IsNotEmpty } from 'class-validator';

export class UpdateTicketStatusDto {
  @IsNotEmpty({ message: 'status is required' })
  @IsIn(['OPEN', 'IN_PROGRESS', 'RESOLVED'], {
    message: 'status must be OPEN, IN_PROGRESS, or RESOLVED',
  })
  status: 'OPEN' | 'IN_PROGRESS' | 'RESOLVED';
}
