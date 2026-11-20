import { Controller, Get, Put, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { PermissionsService, PermissionUpdateItem } from './permissions.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Permissions')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('permissions')
export class PermissionsController {
  constructor(private readonly permissionsService: PermissionsService) {}

  @Get('role/:roleId')
  @ApiOperation({ summary: 'Get complete permission matrix for a role' })
  async getRolePermissions(@Param('roleId') roleId: string) {
    const res = await this.permissionsService.getRolePermissions(roleId);
    return ApiResponse.ok(res);
  }

  @Put('role/:roleId')
  @ApiOperation({ summary: 'Batch update permission matrix for a role' })
  async updateRolePermissions(
    @Param('roleId') roleId: string,
    @Body() body: { permissions: PermissionUpdateItem[] },
  ) {
    const res = await this.permissionsService.updateRolePermissions(roleId, body.permissions);
    return ApiResponse.ok(res, 'Permissions updated successfully');
  }

  @Get('my')
  @ApiOperation({ summary: 'Get current user active permission map' })
  async getMyPermissions(@CurrentUser() user: UserContext) {
    const res = await this.permissionsService.getMyPermissions(user.roleId, user.isSuperAdmin);
    return ApiResponse.ok(res);
  }
}
