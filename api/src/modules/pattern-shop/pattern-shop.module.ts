import { Module } from '@nestjs/common';
import { PatternShopService } from './pattern-shop.service';
import { PatternShopController } from './pattern-shop.controller';

@Module({
  controllers: [PatternShopController],
  providers: [PatternShopService],
  exports: [PatternShopService],
})
export class PatternShopModule {}
