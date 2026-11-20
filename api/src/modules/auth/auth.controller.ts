import { Controller, Post, Body, Get, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { AuthService } from './auth.service';
import { LoginDto, RefreshTokenDto, SelectContextDto } from './dto/auth.dto';
import { Public } from '../../common/decorators/public.decorator';
import { CurrentUser, UserContext } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { ApiResponse } from '../../common/dto/api-response.dto';

@ApiTags('Auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Public()
  @Post('login')
  @ApiOperation({ summary: 'Login user with username and password' })
  async login(@Body() loginDto: LoginDto) {
    const res = await this.authService.login(loginDto);
    return ApiResponse.ok(res, 'Login successful');
  }

  @Public()
  @Post('refresh')
  @ApiOperation({ summary: 'Refresh access token using refresh token' })
  async refresh(@Body() refreshTokenDto: RefreshTokenDto) {
    const res = await this.authService.refreshToken(refreshTokenDto);
    return ApiResponse.ok(res, 'Token refreshed');
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Post('select-context')
  @ApiOperation({ summary: 'Select Company, Unit and Financial Year context' })
  async selectContext(
    @CurrentUser() user: UserContext,
    @Body() selectContextDto: SelectContextDto,
  ) {
    const res = await this.authService.selectContext(user.userId, selectContextDto);
    return ApiResponse.ok(res, 'Context updated');
  }

  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Get('me')
  @ApiOperation({ summary: 'Get current user profile and context' })
  async getMe(@CurrentUser() user: UserContext) {
    const res = await this.authService.getMe(user.userId);
    return ApiResponse.ok(res);
  }
}
