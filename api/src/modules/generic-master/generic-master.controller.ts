import {
  Controller,
  Get,
  Post,
  Put,
  Delete,
  Param,
  Body,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { GenericMasterService } from './generic-master.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';
import { RequirePermission } from '../../common/decorators/permissions.decorator';
import { PermissionsGuard } from '../../common/guards/permissions.guard';

@ApiTags('Generic Masters Engine')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, PermissionsGuard)
@Controller('masters')
export class GenericMasterController {
  constructor(private readonly masterService: GenericMasterService) {}

  @Get('definitions')
  @ApiOperation({ summary: 'List all registered master engine definitions' })
  async listDefinitions() {
    const list = await this.masterService.listMasterDefinitions();
    return ApiResponse.ok(list);
  }

  @Get('definitions/:key')
  @ApiOperation({ summary: 'Get schema configuration, fields, validation, and lookup metadata for a master' })
  async getDefinition(@Param('key') key: string) {
    const def = await this.masterService.getMasterDefinition(key);
    return ApiResponse.ok(def);
  }

  @Get('data/:key')
  @ApiOperation({ summary: 'List records for any master with search, sort, and pagination' })
  async listData(
    @Param('key') key: string,
    @CurrentUser() user: UserContext,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
    @Query('search') search?: string,
    @Query('sortBy') sortBy?: string,
    @Query('sortOrder') sortOrder?: 'ASC' | 'DESC',
  ) {
    const res = await this.masterService.listMasterData(key, user.companyId, {
      page,
      limit,
      search,
      sortBy,
      sortOrder,
    });
    return ApiResponse.ok(res.items, undefined, {
      total: res.total,
      page: res.page,
      limit: res.limit,
      totalPages: res.totalPages,
    });
  }

  @Get('data/:key/:id')
  @ApiOperation({ summary: 'Get a single master record by ID' })
  async getRecord(@Param('key') key: string, @Param('id') id: string) {
    const item = await this.masterService.getMasterRecord(key, id);
    return ApiResponse.ok(item);
  }

  @Post('data/:key')
  @ApiOperation({ summary: 'Create a new record in master engine' })
  async createRecord(
    @Param('key') key: string,
    @CurrentUser() user: UserContext,
    @Body() body: Record<string, any>,
  ) {
    const item = await this.masterService.createMasterRecord(
      key,
      user.companyId,
      body,
      user.userId,
    );
    return ApiResponse.ok(item, 'Record created successfully');
  }

  @Put('data/:key/:id')
  @ApiOperation({ summary: 'Update an existing record in master engine' })
  async updateRecord(
    @Param('key') key: string,
    @Param('id') id: string,
    @CurrentUser() user: UserContext,
    @Body() body: Record<string, any>,
  ) {
    const item = await this.masterService.updateMasterRecord(
      key,
      id,
      user.companyId,
      body,
      user.userId,
    );
    return ApiResponse.ok(item, 'Record updated successfully');
  }

  @Delete('data/:key/:id')
  @ApiOperation({ summary: 'Delete a record from master engine' })
  async deleteRecord(@Param('key') key: string, @Param('id') id: string) {
    const res = await this.masterService.deleteMasterRecord(key, id);
    return ApiResponse.ok(res, 'Record deleted successfully');
  }

  @Get('lookup/:key')
  @ApiOperation({ summary: 'Lightweight lookup data (id, code, name) for search and dropdowns' })
  async getLookup(@Param('key') key: string, @CurrentUser() user: UserContext) {
    const list = await this.masterService.getMasterLookup(key, user.companyId);
    return ApiResponse.ok(list);
  }
}
