import { Controller, Get, Post, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { MaintenanceService } from './maintenance.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Maintenance Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('maintenance')
export class MaintenanceController {
  constructor(private readonly maintService: MaintenanceService) {}

  @Post('breakdown')
  @ApiOperation({ summary: 'Log Equipment Breakdown Entry' })
  async logBreakdown(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.maintService.logBreakdown(body, user);
    return ApiResponse.ok(res, 'Breakdown entry logged');
  }

  @Post('pm-schedule')
  @ApiOperation({ summary: 'Create Preventive Maintenance Schedule' })
  async createPmSchedule(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.maintService.createPmSchedule(body, user);
    return ApiResponse.ok(res, 'PM Schedule created');
  }

  @Post('spare-issue')
  @ApiOperation({ summary: 'Issue Maintenance Spare part & deduct consumable stock' })
  async issueSpare(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.maintService.issueMaintenanceSpare(body, user);
    return ApiResponse.ok(res, 'Maintenance spare issued successfully');
  }
}
