import { Module } from '@nestjs/common';
import { JobworkController } from './jobwork.controller';
import { JobworkService } from './jobwork.service';
import { NumberingModule } from '../numbering/numbering.module';
import { StockLedgerModule } from '../stock-ledger/stock-ledger.module';

@Module({
  imports: [NumberingModule, StockLedgerModule],
  controllers: [JobworkController],
  providers: [JobworkService],
  exports: [JobworkService],
})
export class JobworkModule {}
