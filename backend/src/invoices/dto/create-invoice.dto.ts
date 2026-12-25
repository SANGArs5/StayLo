import {
  IsUUID,
  IsInt,
  IsNumber,
  IsPositive,
  Min,
  Max,
  IsDateString,
  IsString,
  IsOptional,
  IsBoolean,
} from 'class-validator';
import { Type } from 'class-transformer';

export class CreateInvoiceDto {
  @IsUUID('4', { message: 'lease_id must be a valid UUID' })
  lease_id: string;

  @IsInt({ message: 'billing_month must be an integer between 1 and 12' })
  @Min(1)
  @Max(12)
  @Type(() => Number)
  billing_month: number;

  @IsInt({ message: 'billing_year must be a valid 4-digit year' })
  @Min(2020)
  @Max(2100)
  @Type(() => Number)
  billing_year: number;

  @IsDateString({}, { message: 'issue_date must be a valid ISO date string' })
  issue_date: string;

  @IsDateString({}, { message: 'due_date must be a valid ISO date string' })
  due_date: string;

  @IsNumber({}, { message: 'room_rent must be a number' })
  @Min(0, { message: 'room_rent cannot be negative' })
  @Type(() => Number)
  room_rent: number;

  @IsOptional()
  @IsNumber({}, { message: 'water_fee must be a number' })
  @Min(0, { message: 'water_fee cannot be negative' })
  @Type(() => Number)
  water_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'electricity_fee must be a number' })
  @Min(0, { message: 'electricity_fee cannot be negative' })
  @Type(() => Number)
  electricity_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'garbage_fee must be a number' })
  @Min(0, { message: 'garbage_fee cannot be negative' })
  @Type(() => Number)
  garbage_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'motor_parking_fee must be a number' })
  @Min(0, { message: 'motor_parking_fee cannot be negative' })
  @Type(() => Number)
  motor_parking_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'bike_parking_fee must be a number' })
  @Min(0, { message: 'bike_parking_fee cannot be negative' })
  @Type(() => Number)
  bike_parking_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'car_parking_fee must be a number' })
  @Min(0, { message: 'car_parking_fee cannot be negative' })
  @Type(() => Number)
  car_parking_fee?: number;

  @IsOptional()
  @IsNumber({}, { message: 'other_charges must be a number' })
  @Min(0, { message: 'other_charges cannot be negative' })
  @Type(() => Number)
  other_charges?: number;

  @IsOptional()
  @IsNumber()
  @Type(() => Number)
  total_amount?: number;

  @IsOptional()
  @IsString()
  aba_account_name?: string;

  @IsOptional()
  @IsString()
  aba_account_number?: string;

  @IsOptional()
  @IsString()
  khqr_image_url?: string;

  @IsOptional()
  @IsBoolean()
  @Type(() => Boolean)
  require_payment_receipt?: boolean;
}
