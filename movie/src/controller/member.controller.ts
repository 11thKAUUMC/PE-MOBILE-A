import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiOperation, ApiParam, ApiTags } from '@nestjs/swagger';
import {
  ApiAuthenticated,
  ApiErrors,
  ApiJsonResponse,
  ApiSuccess,
} from '../swagger/swagger-responses';
import { LoginMember } from '../decorator/login-member.decorator';
import { MemberUpdateRequestDto } from '../dto/member-update-request.dto';
import { AuthGuard } from '../guard/auth.guard';
import { CreateMemberDto } from '../dto/create-member.dto';
import { MemberService } from '../service/member.service';

const memberExample = {
  email: 'week9@example.com',
  nickname: '영화챌린저',
};
const myInfoExample = {
  ...memberExample,
  createdAt: '2026-11-21T00:00:00.000Z',
};

@ApiTags('회원')
@Controller('members')
export class MemberController {
  constructor(private readonly memberService: MemberService) {}

  @Get('nickname/:nickname')
  @ApiOperation({ summary: '회원가입 닉네임 사용 가능 여부 확인' })
  @ApiParam({ name: 'nickname', example: memberExample.nickname })
  @ApiJsonResponse(200, '닉네임 사용 가능 여부', { available: true })
  checkNickname(@Param('nickname') nickname: string) {
    return this.memberService.checkNickname(nickname);
  }

  @Get('email/:email')
  @ApiOperation({ summary: '회원가입 이메일 사용 가능 여부 확인' })
  @ApiParam({ name: 'email', example: memberExample.email })
  @ApiJsonResponse(200, '이메일 사용 가능 여부', { available: true })
  checkEmail(@Param('email') email: string) {
    return this.memberService.checkEmail(email);
  }

  @Post()
  @ApiOperation({ summary: '이메일과 닉네임으로 회원가입' })
  @ApiSuccess(201, '회원가입에 성공했습니다.', {
    memberId: 1,
    ...memberExample,
  })
  @ApiErrors(400, '입력 형식 오류', 'invalidEmail')
  @ApiErrors(
    409,
    '이메일 또는 닉네임 중복',
    'emailDuplicate',
    'nicknameDuplicate',
  )
  async signUp(@Body() dto: CreateMemberDto) {
    return {
      isSuccess: true,
      code: 'COMMON201',
      message: '회원가입에 성공했습니다.',
      result: await this.memberService.signUp(dto),
    };
  }

  @Get('me')
  @UseGuards(AuthGuard)
  @ApiAuthenticated()
  @ApiOperation({ summary: '내 이메일, 닉네임, 가입일 조회' })
  @ApiSuccess(200, '회원 정보를 조회했습니다.', myInfoExample)
  @ApiErrors(404, '회원 없음', 'memberMissing')
  async getMyInfo(@LoginMember() memberId: number) {
    return {
      isSuccess: true,
      code: 'COMMON200',
      message: '회원 정보를 조회했습니다.',
      result: await this.memberService.getMyInfo(memberId),
    };
  }

  @Patch('me')
  @UseGuards(AuthGuard)
  @ApiAuthenticated()
  @ApiOperation({ summary: '내 닉네임 수정' })
  @ApiSuccess(200, '회원 정보를 수정했습니다.', {
    ...myInfoExample,
    nickname: '새닉네임',
  })
  @ApiErrors(400, '닉네임 입력 형식 오류', 'invalidNickname')
  @ApiErrors(404, '회원 없음', 'memberMissing')
  @ApiErrors(409, '닉네임 중복', 'myNicknameDuplicate')
  async updateMyInfo(
    @LoginMember() memberId: number,
    @Body() dto: MemberUpdateRequestDto,
  ) {
    return {
      isSuccess: true,
      code: 'COMMON200',
      message: '회원 정보를 수정했습니다.',
      result: await this.memberService.updateMyInfo(memberId, dto),
    };
  }
}
