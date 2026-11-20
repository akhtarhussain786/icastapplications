import { Module } from '@nestjs/common';
import { GenericMasterService } from './generic-master.service';
import { GenericMasterController } from './generic-master.controller';

@Module({
  controllers: [GenericMasterController],
  providers: [GenericMasterService],
  exports: [GenericMasterService],
})
export class GenericMasterModule {}
