import { Body, Controller, HttpCode, HttpStatus, Post } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ApiErrors, ApiSuccess } from '../swagger/swagger-responses';
import { LoginRequestDto } from '../dto/login-request.dto';
import { AuthService } from '../service/auth.service';

@ApiTags('인증')
@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('login')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: '로그인하고 JWT 발급받기' })
  @ApiSuccess(200, '로그인에 성공했습니다.', {
    nickname: '영화챌린저',
    accessToken: '<JWT>',
  })
  @ApiErrors(400, '입력 형식 오류', 'invalidLogin')
  @ApiErrors(401, '이메일 또는 비밀번호 불일치', 'invalidCredentials')
  async login(@Body() dto: LoginRequestDto) {
    return {
      isSuccess: true,
      code: 'COMMON200',
      message: '로그인에 성공했습니다.',
      result: await this.authService.login(dto),
    };
  }
}
