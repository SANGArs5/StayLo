import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  UseGuards,
  HttpCode,
  HttpStatus,
  ParseUUIDPipe,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { RoomsService } from './rooms.service';
import { CreateRoomDto } from './dto/create-room.dto';
import { UpdateRoomDto } from './dto/update-room.dto';

@Controller('rooms')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles('LANDLORD')
export class RoomsController {
  constructor(private readonly roomsService: RoomsService) {}

  @Get()
  async getRooms(@CurrentUser('id') landlordId: string) {
    return this.roomsService.findAllForLandlord(landlordId);
  }

  @Post()
  @HttpCode(HttpStatus.CREATED)
  async createRoom(
    @CurrentUser('id') landlordId: string,
    @Body() dto: CreateRoomDto,
  ) {
    return this.roomsService.createRoom(landlordId, dto);
  }

  @Patch(':id')
  async updateRoom(
    @CurrentUser('id') landlordId: string,
    @Param('id', ParseUUIDPipe) roomId: string,
    @Body() dto: UpdateRoomDto,
  ) {
    return this.roomsService.updateRoom(landlordId, roomId, dto);
  }

  @Delete(':id')
  async deleteRoom(
    @CurrentUser('id') landlordId: string,
    @Param('id', ParseUUIDPipe) roomId: string,
  ) {
    return this.roomsService.deleteRoom(landlordId, roomId);
  }
}
