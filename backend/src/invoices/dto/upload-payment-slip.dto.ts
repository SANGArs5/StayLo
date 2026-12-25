import { IsNotEmpty, IsString } from 'class-validator';

export class UploadPaymentSlipDto {
  @IsString()
  @IsNotEmpty({ message: 'receipt_image_url is required' })
  receipt_image_url: string;
}
