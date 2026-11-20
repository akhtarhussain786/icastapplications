import { Controller, Get, Post, Body, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JobworkService } from './jobwork.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Job Work & Machine Shop Module')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('jobwork')
export class JobworkController {
  constructor(private readonly jwService: JobworkService) {}

  @Post('out')
  @ApiOperation({ summary: 'Create Job Out Delivery Challan' })
  async createJobOut(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.jwService.createJobOut(body, user);
    return ApiResponse.ok(res, 'Job Out Delivery Challan created successfully');
  }

  @Post('return')
  @ApiOperation({ summary: 'Record Job Return with finished castings and scrap reconciliation' })
  async recordJobReturn(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.jwService.recordJobReturn(body, user);
    return ApiResponse.ok(res, 'Job Return logged & stock updated');
  }

  @Get('pending-outs')
  @ApiOperation({ summary: 'List pending Job Outs for return selection' })
  async getPendingOuts(@CurrentUser() user: UserContext) {
    const res = await this.jwService.getPendingJobOuts(user.companyId);
    return ApiResponse.ok(res);
  }

  @Get('itc-5c')
  @ApiOperation({ summary: 'ITC-5C / Section 143 GST statutory register and 365-day ageing' })
  async getItc5c(@CurrentUser() user: UserContext) {
    const res = await this.jwService.getItc5cRegister(user.companyId);
    return ApiResponse.ok(res);
  }

  @Post('machine-shop/rejection')
  @ApiOperation({ summary: 'Record Machine Shop Rejection' })
  async recordRejection(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.jwService.recordMachineShopRejection(body, user);
    return ApiResponse.ok(res, 'Machine shop rejection recorded');
  }

  @Post('machine-shop/scrap')
  @ApiOperation({ summary: 'Record Machine Shop Scrap (chips & turnings)' })
  async recordScrap(@CurrentUser() user: UserContext, @Body() body: any) {
    const res = await this.jwService.recordMachineShopScrap(body, user);
    return ApiResponse.ok(res, 'Machine shop scrap logged to foundry returns');
  }
}
