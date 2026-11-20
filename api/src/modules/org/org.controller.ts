import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { OrgService } from './org.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';
import { Public } from '../../common/decorators/public.decorator';

@ApiTags('Organization')
@Controller('org')
export class OrgController {
  constructor(private readonly orgService: OrgService) {}

  @Public()
  @Get('companies')
  @ApiOperation({ summary: 'List all companies (used for login / selection)' })
  async getCompanies() {
    const list = await this.orgService.getCompanies();
    return ApiResponse.ok(list);
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('units')
  @ApiOperation({ summary: 'List units for current company' })
  async getUnits(@CurrentUser() user: UserContext, @Query('companyId') companyId?: string) {
    const list = await this.orgService.getUnits(companyId || user.companyId);
    return ApiResponse.ok(list);
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('financial-years')
  @ApiOperation({ summary: 'List financial years for current company' })
  async getFinancialYears(
    @CurrentUser() user: UserContext,
    @Query('companyId') companyId?: string,
  ) {
    const list = await this.orgService.getFinancialYears(companyId || user.companyId);
    return ApiResponse.ok(list);
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('departments')
  @ApiOperation({ summary: 'List departments for current company' })
  async getDepartments(@CurrentUser() user: UserContext) {
    const list = await this.orgService.getDepartments(user.companyId);
    return ApiResponse.ok(list);
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('shifts')
  @ApiOperation({ summary: 'List shifts for current company' })
  async getShifts(@CurrentUser() user: UserContext) {
    const list = await this.orgService.getShifts(user.companyId);
    return ApiResponse.ok(list);
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('roles')
  @ApiOperation({ summary: 'List roles' })
  async getRoles(@CurrentUser() user: UserContext) {
    const list = await this.orgService.getRoles(user.companyId);
    return ApiResponse.ok(list);
  }
}
