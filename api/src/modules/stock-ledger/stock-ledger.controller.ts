import { Controller, Get, Post, Body, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { StockLedgerService, StockPostingEntry, StockType } from './stock-ledger.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Stock Ledger Engine')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('stock')
export class StockLedgerController {
  constructor(private readonly stockService: StockLedgerService) {}

  @Get('balance')
  @ApiOperation({ summary: 'Get current stock balance and average rate for an item' })
  async getBalance(
    @CurrentUser() user: UserContext,
    @Query('itemId') itemId: string,
    @Query('batchHeatNo') batchHeatNo?: string,
  ) {
    const res = await this.stockService.getBalance(
      user.companyId,
      user.unitId,
      itemId,
      batchHeatNo,
    );
    return ApiResponse.ok(res);
  }

  @Get('register')
  @ApiOperation({ summary: 'Stock Ledger Register with date range, item and batch filters' })
  async getRegister(
    @CurrentUser() user: UserContext,
    @Query('itemId') itemId?: string,
    @Query('stockType') stockType?: StockType,
    @Query('batchHeatNo') batchHeatNo?: string,
    @Query('fromDate') fromDate?: string,
    @Query('toDate') toDate?: string,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    const res = await this.stockService.getLedgerRegister(user.companyId, user.unitId, {
      itemId,
      stockType,
      batchHeatNo,
      fromDate,
      toDate,
      page,
      limit,
    });
    return ApiResponse.ok(res.items, undefined, {
      total: res.total,
      page: res.page,
      limit: res.limit,
      totalPages: res.totalPages,
    });
  }

  @Get('summary')
  @ApiOperation({ summary: 'Aggregated stock valuation and totals by stock type' })
  async getSummary(
    @CurrentUser() user: UserContext,
    @Query('stockType') stockType?: StockType,
  ) {
    const res = await this.stockService.getStockSummary(user.companyId, user.unitId, stockType);
    return ApiResponse.ok(res);
  }

  @Post('post')
  @ApiOperation({ summary: 'Direct stock posting (used by stock-affecting documents)' })
  async postEntry(
    @CurrentUser() user: UserContext,
    @Body() entry: Omit<StockPostingEntry, 'companyId' | 'unitId' | 'fyId' | 'userId'>,
  ) {
    const res = await this.stockService.postEntry({
      ...entry,
      companyId: user.companyId,
      unitId: user.unitId,
      fyId: user.fyId,
      userId: user.userId,
    });
    return ApiResponse.ok(res, 'Stock ledger posted successfully');
  }
}
