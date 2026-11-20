import { Controller, Get, Post, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { ProductionService } from './production.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Production Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('production')
export class ProductionController {
  constructor(private readonly prodService: ProductionService) {}

  @Post('melting')
  @ApiOperation({ summary: 'Log Induction Furnace Melting Heat Entry with charge mix & power' })
  async createMelting(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.prodService.createMeltingEntry(body, user);
    return ApiResponse.ok(res, 'Melting heat entry recorded successfully');
  }

  @Post('pouring')
  @ApiOperation({ summary: 'Record Ladle Pouring into mold line' })
  async recordPouring(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.prodService.createPouringEntry(body, user);
    return ApiResponse.ok(res, 'Pouring entry recorded');
  }

  @Post('casting-rejection')
  @ApiOperation({ summary: 'Record stage casting rejection with reason & weight' })
  async recordRejection(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.prodService.recordCastingRejection(body, user);
    return ApiResponse.ok(res, 'Rejection recorded');
  }

  @Get('heat-clearance/:heatNo')
  @ApiOperation({ summary: 'Inspect heat clearance: chemical, mechanical, micro analyses' })
  async getHeatClearance(@CurrentUser() user: UserContext, @Param('heatNo') heatNo: string) {
    const res = await this.prodService.getHeatClearanceDetails(heatNo, user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('plan-vs-actual')
  @ApiOperation({ summary: 'Daily Mold, Core, Melt/Pour Plan vs Actual Production tracking' })
  async getPlanVsActual(@CurrentUser() user: UserContext) {
    const res = await this.prodService.getPlanningVsActual(user.companyId);
    return ApiResponse.ok(res);
  }
}
