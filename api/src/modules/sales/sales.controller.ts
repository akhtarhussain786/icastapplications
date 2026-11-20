import { Controller, Get, Post, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { SalesService } from './sales.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Sales & Dispatch Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('sales')
export class SalesController {
  constructor(private readonly salesService: SalesService) {}

  @Post('invoice')
  @ApiOperation({ summary: 'Create GST Sales Invoice with IRN / E-Way bill generation & Stock deduction' })
  async createInvoice(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.salesService.createSalesInvoice(body, user);
    return ApiResponse.ok(res, 'GST Sales Invoice created & stock deducted successfully');
  }

  @Get('invoice/:id')
  @ApiOperation({ summary: 'Get full invoice details with items and tax breakdown for printing' })
  async getInvoice(@CurrentUser() user: UserContext, @Param('id') id: string) {
    const res = await this.salesService.getInvoiceDetails(id, user.companyId);
    return ApiResponse.ok(res);
  }

  @Post('dispatch-advice')
  @ApiOperation({ summary: 'Create Dispatch Advice Note' })
  async createDispatch(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.salesService.createDispatchAdvice(body, user);
    return ApiResponse.ok(res, 'Dispatch Advice generated successfully');
  }

  @Post('payment-receipt')
  @ApiOperation({ summary: 'Record Customer Payment Receipt against Invoice' })
  async recordReceipt(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.salesService.recordPaymentReceipt(body, user);
    return ApiResponse.ok(res, 'Payment Receipt posted successfully');
  }
}
