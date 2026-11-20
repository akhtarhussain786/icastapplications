import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { OrgModule } from './modules/org/org.module';
import { MenuModule } from './modules/menu/menu.module';
import { PermissionsModule } from './modules/permissions/permissions.module';
import { GenericMasterModule } from './modules/generic-master/generic-master.module';
import { NumberingModule } from './modules/numbering/numbering.module';
import { TaxEngineModule } from './modules/tax-engine/tax-engine.module';
import { StockLedgerModule } from './modules/stock-ledger/stock-ledger.module';
import { DocumentEngineModule } from './modules/document-engine/document-engine.module';
import { PurchaseModule } from './modules/purchase/purchase.module';
import { StoresModule } from './modules/stores/stores.module';
import { MarketingModule } from './modules/marketing/marketing.module';
import { PatternShopModule } from './modules/pattern-shop/pattern-shop.module';
import { ProductionModule } from './modules/production/production.module';
import { JobworkModule } from './modules/jobwork/jobwork.module';
import { QcModule } from './modules/qc/qc.module';
import { SalesModule } from './modules/sales/sales.module';
import { MaintenanceModule } from './modules/maintenance/maintenance.module';
import { ReportsModule } from './modules/reports/reports.module';
import { OptionsModule } from './modules/options/options.module';
import { DashboardModule } from './modules/dashboard/dashboard.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      envFilePath: '.env',
    }),
    DatabaseModule,
    AuthModule,
    OrgModule,
    MenuModule,
    PermissionsModule,
    GenericMasterModule,
    NumberingModule,
    TaxEngineModule,
    StockLedgerModule,
    DocumentEngineModule,
    PurchaseModule,
    StoresModule,
    MarketingModule,
    PatternShopModule,
    ProductionModule,
    JobworkModule,
    QcModule,
    SalesModule,
    MaintenanceModule,
    ReportsModule,
    OptionsModule,
    DashboardModule,
  ],
})
export class AppModule {}
