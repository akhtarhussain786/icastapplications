import { Controller, Get, Post, Param, Body, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { PurchaseService } from './purchase.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Purchase Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('purchase')
export class PurchaseController {
  constructor(private readonly purchaseService: PurchaseService) {}

  @Post('orders')
  @ApiOperation({ summary: 'Create Purchase Order (Standard, Service, Casting, Job, Pattern)' })
  async createPO(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.purchaseService.createPO(body, user);
    return ApiResponse.ok(res, 'Purchase Order created successfully');
  }

  @Get('orders/register')
  @ApiOperation({ summary: 'Get Purchase Order Register with status and search filters' })
  async getPORegister(@CurrentUser() user: UserContext, @Query() query: any) {
    const res = await this.purchaseService.getPORegister(user.companyId, query);
    return ApiResponse.ok(res.items, undefined, {
      total: res.total,
      page: res.page,
      limit: res.limit,
      totalPages: res.totalPages,
    });
  }

  @Get('orders/:id')
  @ApiOperation({ summary: 'Get Purchase Order by ID with items, services, attachments' })
  async getPO(@Param('id') id: string) {
    const res = await this.purchaseService.getPOById(id);
    return ApiResponse.ok(res);
  }

  @Get('rate-history/:itemId')
  @ApiOperation({ summary: 'Rate History Popup: past purchase rates for an item' })
  async getItemRateHistory(@CurrentUser() user: UserContext, @Param('itemId') itemId: string) {
    const history = await this.purchaseService.getItemRateHistory(user.companyId, itemId);
    return ApiResponse.ok(history);
  }

  @Get('pending-indents')
  @ApiOperation({ summary: 'Load From Purchase Indent: pending approved indents' })
  async getPendingIndents(@CurrentUser() user: UserContext) {
    const indents = await this.purchaseService.getPendingIndents(user.companyId);
    return ApiResponse.ok(indents);
  }

  @Get('approved-quotations')
  @ApiOperation({ summary: 'Load From Quotation: approved vendor quotations' })
  async getApprovedQuotations(
    @CurrentUser() user: UserContext,
    @Query('supplierId') supplierId?: string,
  ) {
    const quotes = await this.purchaseService.getApprovedQuotations(user.companyId, supplierId);
    return ApiResponse.ok(quotes);
  }

  @Get('quotation-compare/:rfqId')
  @ApiOperation({ summary: 'Quotation Compare matrix for an RFQ' })
  async getQuotationCompare(@Param('rfqId') rfqId: string) {
    const matrix = await this.purchaseService.getQuotationCompareMatrix(rfqId);
    return ApiResponse.ok(matrix);
  }
}
