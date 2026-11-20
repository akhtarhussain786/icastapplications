import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { MenuService } from './menu.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Menu')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('menu')
export class MenuController {
  constructor(private readonly menuService: MenuService) {}

  @Get()
  @ApiOperation({ summary: 'Get dynamic menu hierarchy for current authenticated user' })
  async getMenu(@CurrentUser() user: UserContext) {
    const tree = await this.menuService.getUserMenuTree(user.roleId, user.isSuperAdmin);
    return ApiResponse.ok(tree);
  }

  @Get('search')
  @ApiOperation({ summary: 'Global page search (Ctrl+F) matching title, code or module' })
  async searchPages(@CurrentUser() user: UserContext, @Query('q') query: string) {
    if (!query || query.trim() === '') {
      return ApiResponse.ok([]);
    }
    const results = await this.menuService.searchPages(query, user.roleId, user.isSuperAdmin);
    return ApiResponse.ok(results);
  }
}
