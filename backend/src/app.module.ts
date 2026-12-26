import { Module } from '@nestjs/common';
import { ApiController } from './api.controller';
import { ApiService } from './api.service';
import { OtpService } from './otp.service';
import { StoreService } from './store.service';
import { VoiceService } from './voice.service';

@Module({
  controllers: [ApiController],
  providers: [StoreService, ApiService, OtpService, VoiceService],
})
export class AppModule {}
