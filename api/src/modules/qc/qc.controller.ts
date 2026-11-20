import { Controller, Get, Post, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { QcService } from './qc.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('QC & Lab Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('qc')
export class QcController {
  constructor(private readonly qcService: QcService) {}

  @Post('test-certificate')
  @ApiOperation({ summary: 'Generate Test Certificate (TC) pulling chemical + mechanical + micro analyses' })
  async generateTC(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.qcService.generateTestCertificate(body, user);
    return ApiResponse.ok(res, 'Test Certificate generated successfully');
  }

  @Get('test-certificate/:id')
  @ApiOperation({ summary: 'Get full Test Certificate details for viewing or printing' })
  async getTC(@CurrentUser() user: UserContext, @Param('id') id: string) {
    const res = await this.qcService.getTcDetails(id, user.companyId);
    return ApiResponse.ok(res);
  }

  @Post('rejection-to-rm')
  @ApiOperation({ summary: 'Convert Rejected Castings to Foundry Returns Stock' })
  async convertRejToRm(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.qcService.convertRejectionToRm(body, user);
    return ApiResponse.ok(res, 'Casting rejection converted & posted to RM stock');
  }

  @Post('sand-testing')
  @ApiOperation({ summary: 'Record Sand Lab Testing (GCS, Moisture, Permeability, Compactability)' })
  async recordSandTesting(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.qcService.recordSandTesting(body, user);
    return ApiResponse.ok(res, 'Sand test record created');
  }

  @Post('rac')
  @ApiOperation({ summary: 'Record Rejection Analysis Committee (RAC / CAPA) Entry' })
  async recordRac(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.qcService.recordRacEntry(body, user);
    return ApiResponse.ok(res, 'RAC entry logged');
  }
}
