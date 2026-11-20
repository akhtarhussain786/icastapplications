import { Controller, Get, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { NumberingService } from './numbering.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Numbering')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('numbering')
export class NumberingController {
  constructor(private readonly numberingService: NumberingService) {}

  @Get('preview/:docType')
  @ApiOperation({ summary: 'Preview next auto-number for a document type without incrementing' })
  async preview(@Param('docType') docType: string, @CurrentUser() user: UserContext) {
    const docNo = await this.numberingService.previewNextDocNo(
      user.companyId,
      user.fyId,
      docType,
    );
    return ApiResponse.ok({ docNo, docType });
  }

  @Get('series')
  @ApiOperation({ summary: 'List all number series for company' })
  async listSeries(@CurrentUser() user: UserContext) {
    const list = await this.numberingService.listNumberSeries(user.companyId);
    return ApiResponse.ok(list);
  }
}
