import {
  Controller,
  Get,
  Post,
  Put,
  Param,
  Body,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { DocumentEngineService } from './document-engine.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Document Engine')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('documents')
export class DocumentEngineController {
  constructor(private readonly docService: DocumentEngineService) {}

  @Post(':docType')
  @ApiOperation({ summary: 'Create a new document with auto-numbering, header and line items' })
  async createDocument(
    @Param('docType') docType: string,
    @CurrentUser() user: UserContext,
    @Body() body: { header: Record<string, any>; items?: Array<Record<string, any>> },
  ) {
    const res = await this.docService.createDocument(
      docType,
      body.header,
      body.items || [],
      user,
    );
    return ApiResponse.ok(res, 'Document created successfully');
  }

  @Get(':docType/register')
  @ApiOperation({ summary: 'Universal document register (search, status filter, date range, pagination)' })
  async getRegister(
    @Param('docType') docType: string,
    @CurrentUser() user: UserContext,
    @Query('search') search?: string,
    @Query('status') status?: string,
    @Query('fromDate') fromDate?: string,
    @Query('toDate') toDate?: string,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    const res = await this.docService.getRegister(docType, user.companyId, user.unitId, {
      search,
      status,
      fromDate,
      toDate,
      page,
      limit,
    });
    return ApiResponse.ok(res.items, undefined, {
      total: res.total,
      page: res.page,
      limit: res.limit,
      totalPages: res.totalPages,
    });
  }

  @Get(':docType/:id')
  @ApiOperation({ summary: 'Get full document details (header, line items, attachments, approvals)' })
  async getDocument(@Param('docType') docType: string, @Param('id') id: string) {
    const res = await this.docService.getDocument(docType, id);
    return ApiResponse.ok(res);
  }

  @Put(':docType/:id')
  @ApiOperation({ summary: 'Update document in DRAFT mode' })
  async updateDocument(
    @Param('docType') docType: string,
    @Param('id') id: string,
    @CurrentUser() user: UserContext,
    @Body() body: { header: Record<string, any>; items?: Array<Record<string, any>> },
  ) {
    const res = await this.docService.updateDocument(
      docType,
      id,
      body.header,
      body.items || [],
      user,
    );
    return ApiResponse.ok(res, 'Document updated successfully');
  }

  @Post(':docType/:id/status')
  @ApiOperation({ summary: 'Change document status: SUBMIT, APPROVE, REJECT, CANCEL, CLOSE' })
  async changeStatus(
    @Param('docType') docType: string,
    @Param('id') id: string,
    @CurrentUser() user: UserContext,
    @Body() body: { action: 'SUBMIT' | 'APPROVE' | 'REJECT' | 'CANCEL' | 'CLOSE'; comments?: string },
  ) {
    const res = await this.docService.changeStatus(
      docType,
      id,
      body.action,
      body.comments || '',
      user,
    );
    return ApiResponse.ok(res, `Document status changed to ${res.statusTo}`);
  }

  @Post(':docType/:id/attachments')
  @ApiOperation({ summary: 'Attach reference document (Ref. Doc tab)' })
  async addAttachment(
    @Param('docType') docType: string,
    @Param('id') id: string,
    @CurrentUser() user: UserContext,
    @Body() body: { fileName: string; filePath: string; fileSize?: number; mimeType?: string },
  ) {
    const res = await this.docService.addAttachment(docType, id, body, user);
    return ApiResponse.ok(res, 'Attachment added');
  }
}
