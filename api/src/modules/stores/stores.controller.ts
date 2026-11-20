import { Controller, Get, Post, Body, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { StoresService } from './stores.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Stores Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('stores')
export class StoresController {
  constructor(private readonly storesService: StoresService) {}

  @Post('grn')
  @ApiOperation({ summary: 'Create Material Inward - GRN Batchwise & post accepted stock to ledger' })
  async createGRN(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.storesService.createGRNBatchwise(body, user);
    return ApiResponse.ok(res, 'GRN posted and stock updated');
  }

  @Post('issue')
  @ApiOperation({ summary: 'Issue Material to Heat / Dept & deduct from stock ledger' })
  async createIssue(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.storesService.createMaterialIssue(body, user);
    return ApiResponse.ok(res, 'Material issued and stock updated');
  }

  @Post('opening-stock')
  @ApiOperation({ summary: 'Post Opening Stock (RM, FG, Pattern, Core) to stock ledger' })
  async postOpeningStock(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.storesService.postOpeningStock(body, user);
    return ApiResponse.ok(res, 'Opening stock recorded');
  }

  @Get('pending-pos')
  @ApiOperation({ summary: 'Get approved POs with pending balances to load into GRN' })
  async getPendingPOs(@CurrentUser() user: UserContext) {
    const pos = await this.storesService.getPendingPOs(user.companyId);
    return ApiResponse.ok(pos);
  }
}
