import { Controller, Get, Post, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { DashboardService } from './dashboard.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Dashboards Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('dashboard')
export class DashboardController {
  constructor(private readonly dashService: DashboardService) {}

  @Get('executive')
  @ApiOperation({ summary: 'Executive Dashboard 4 KPI cards, daily 30-day sales, and casting profitability' })
  async getExecutive(@CurrentUser() user: UserContext) {
    const res = await this.dashService.getExecutiveKpis(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('stores')
  @ApiOperation({ summary: 'Store Inventory Valuation Summary' })
  async getStores(@CurrentUser() user: UserContext) {
    const res = await this.dashService.getStoreSummary(user.companyId);
    return ApiResponse.ok(res);
  }

  @Post('send-alert')
  @ApiOperation({ summary: 'Send Email / WhatsApp document dispatch notification' })
  async sendAlert(@Body() body: any) {
    const res = await this.dashService.sendAlert(body);
    return ApiResponse.ok(res, 'Alert dispatched via gateway');
  }
}
