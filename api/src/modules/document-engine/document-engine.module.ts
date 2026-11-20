import { Module } from '@nestjs/common';
import { DocumentEngineService } from './document-engine.service';
import { DocumentEngineController } from './document-engine.controller';
import { NumberingModule } from '../numbering/numbering.module';
import { StockLedgerModule } from '../stock-ledger/stock-ledger.module';

@Module({
  imports: [NumberingModule, StockLedgerModule],
  controllers: [DocumentEngineController],
  providers: [DocumentEngineService],
  exports: [DocumentEngineService],
})
export class DocumentEngineModule {}
