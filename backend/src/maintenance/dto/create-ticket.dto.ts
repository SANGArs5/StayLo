import { IsIn, IsNotEmpty, IsOptional, IsString } from 'class-validator';

export class CreateTicketDto {
  @IsString()
  @IsNotEmpty({ message: 'title is required' })
  title: string;

  @IsOptional()
  @IsString()
  description?: string;

  @IsOptional()
  @IsIn(['LOW', 'MEDIUM', 'HIGH'], {
    message: 'urgency must be LOW, MEDIUM, or HIGH',
  })
  urgency?: 'LOW' | 'MEDIUM' | 'HIGH';

  @IsOptional()
  @IsString()
  image_url?: string;

  @IsOptional()
  @IsString()
  room_id?: string;

  @IsOptional()
  @IsString()
  landlord_id?: string;

  @IsOptional()
  @IsString()
  lease_id?: string;
}
