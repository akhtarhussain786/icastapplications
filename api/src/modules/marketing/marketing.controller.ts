import { Controller, Get, Post, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { MarketingService } from './marketing.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Marketing Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('marketing')
export class MarketingController {
  constructor(private readonly marketingService: MarketingService) {}

  @Post('cost-estimation/calculate')
  @ApiOperation({ summary: 'Calculate detailed casting costing with raw metal, melting, process, overhead, profit' })
  async calculateCost(@Body() body: any) {
    const res = await this.marketingService.calculateCastingCost(body);
    return ApiResponse.ok(res);
  }

  @Post('cost-estimation')
  @ApiOperation({ summary: 'Save approved Cost Estimation record' })
  async saveCostEstimation(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.marketingService.saveCostEstimation(body, user);
    return ApiResponse.ok(res, 'Cost estimation saved successfully');
  }

  @Post('customer-orders')
  @ApiOperation({ summary: 'Book Customer Order from Quotation / PO' })
  async createCustomerOrder(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.marketingService.createCustomerOrder(body, user);
    return ApiResponse.ok(res, 'Customer Order created successfully');
  }

  @Get('customer-orders')
  @ApiOperation({ summary: 'List customer orders with status & customer details' })
  async getCustomerOrders(@CurrentUser() user: UserContext) {
    const orders = await this.marketingService.getCustomerOrders(user.companyId);
    return ApiResponse.ok(orders);
  }
}
