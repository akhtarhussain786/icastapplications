import { Controller, Post, Get, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { TaxEngineService, TaxCalculationInput } from './tax-engine.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Tax Engine')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('tax')
export class TaxEngineController {
  constructor(private readonly taxService: TaxEngineService) {}

  @Post('calculate')
  @ApiOperation({ summary: 'Calculate CGST/SGST vs IGST based on state codes and HSN/template' })
  async calculate(
    @CurrentUser() user: UserContext,
    @Body() body: Omit<TaxCalculationInput, 'companyId'>,
  ) {
    const res = await this.taxService.calculateTax({
      ...body,
      companyId: user.companyId,
    });
    return ApiResponse.ok(res);
  }

  @Get('templates')
  @ApiOperation({ summary: 'List all active GST tax templates' })
  async listTemplates(@CurrentUser() user: UserContext) {
    const templates = await this.taxService.listTemplates(user.companyId);
    return ApiResponse.ok(templates);
  }

  @Get('hsn-mappings')
  @ApiOperation({ summary: 'List HSN to GST template mappings' })
  async listHsnMappings(@CurrentUser() user: UserContext) {
    const list = await this.taxService.listHsnMappings(user.companyId);
    return ApiResponse.ok(list);
  }
}
