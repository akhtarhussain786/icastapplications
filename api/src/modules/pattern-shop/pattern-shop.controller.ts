import { Controller, Get, Post, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { PatternShopService } from './pattern-shop.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Pattern Shop Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('pattern-shop')
export class PatternShopController {
  constructor(private readonly patternService: PatternShopService) {}

  @Get('dashboard')
  @ApiOperation({ summary: 'Pattern status, life cycle usage, location overview' })
  async getDashboard(@CurrentUser() user: UserContext) {
    const list = await this.patternService.getPatternShopDashboard(user.companyId);
    return ApiResponse.ok(list);
  }

  @Post('release')
  @ApiOperation({ summary: 'Release pattern to molding line' })
  async releasePattern(
    @CurrentUser() user: UserContext,
    @Body() body: { patternId: string; moldlineId: string },
  ) {
    const res = await this.patternService.releasePattern(body.patternId, body.moldlineId, user);
    return ApiResponse.ok(res, 'Pattern released to mold line');
  }

  @Post('return')
  @ApiOperation({ summary: 'Return pattern to rack and increment life cycles by molds produced' })
  async returnPattern(
    @CurrentUser() user: UserContext,
    @Body() body: { patternId: string; moldsProduced: number; condition: string },
  ) {
    const res = await this.patternService.returnPattern(
      body.patternId,
      body.moldsProduced,
      body.condition,
      user,
    );
    return ApiResponse.ok(res, 'Pattern returned and life cycles recorded');
  }

  @Post('tool-life-reset')
  @ApiOperation({ summary: 'Reset pattern tool life with reason and new cycle capacity' })
  async resetToolLife(
    @CurrentUser() user: UserContext,
    @Body() body: { patternId: string; newLifeCycles: number; reason: string },
  ) {
    const res = await this.patternService.resetToolLife(
      body.patternId,
      body.newLifeCycles,
      body.reason,
      user,
    );
    return ApiResponse.ok(res, 'Pattern tool life reset successfully');
  }
}
