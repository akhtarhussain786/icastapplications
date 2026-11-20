import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { ReportsService } from './reports.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Reports Engine Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('reports')
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get('stock-balance')
  @ApiOperation({ summary: 'Stock Balance & Valuation Report (RM, FG, Scrap, Consumables)' })
  async getStock(@CurrentUser() user: UserContext) {
    const res = await this.reportsService.getStockValuation(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('production-yield')
  @ApiOperation({ summary: 'Heat-Wise Production & Yield Analysis' })
  async getYield(@CurrentUser() user: UserContext) {
    const res = await this.reportsService.getProductionYield(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('rejection-pareto')
  @ApiOperation({ summary: 'Casting Rejection Pareto Analysis' })
  async getPareto(@CurrentUser() user: UserContext) {
    const res = await this.reportsService.getRejectionPareto(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('casting-profitability')
  @ApiOperation({ summary: 'Casting Part Wise Profitability & Gross Margin Report' })
  async getProfitability(@CurrentUser() user: UserContext) {
    const res = await this.reportsService.getCastingProfitability(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('gst-summary')
  @ApiOperation({ summary: 'GST GSTR-1 & 3B Tax Summary' })
  async getGst(@CurrentUser() user: UserContext) {
    const res = await this.reportsService.getGstSummary(user.companyId);
    return ApiResponse.ok(res);
  }
}
