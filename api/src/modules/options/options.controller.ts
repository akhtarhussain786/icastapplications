import { Controller, Get, Post, Put, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { OptionsService } from './options.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Options & Administration Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('options')
export class OptionsController {
  constructor(private readonly optService: OptionsService) {}

  @Get('users')
  @ApiOperation({ summary: 'List all company users and roles' })
  async getUsers(@CurrentUser() user: UserContext) {
    const res = await this.optService.listUsers(user.companyId);
    return ApiResponse.ok(res);
  }

  @Post('users')
  @ApiOperation({ summary: 'Create new user with encrypted password and role' })
  async createUser(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.optService.createUser(body, user);
    return ApiResponse.ok(res, 'User created successfully');
  }

  @Get('number-series')
  @ApiOperation({ summary: 'List document auto-numbering series configurations' })
  async getSeries(@CurrentUser() user: UserContext) {
    const res = await this.optService.listNumberSeries(user.companyId);
    return ApiResponse.ok(res);
  }

  @Put('number-series/:id')
  @ApiOperation({ summary: 'Update number series prefix, padding, and separator' })
  async updateSeries(@Param('id') id: string, @Body() body: any) {
    const res = await this.optService.updateNumberSeries(id, body);
    return ApiResponse.ok(res, 'Number series updated');
  }

  @Post('backup')
  @ApiOperation({ summary: 'Trigger secure database backup' })
  async backup() {
    const res = await this.optService.backupDatabase();
    return ApiResponse.ok(res, 'Backup process initiated');
  }
}
