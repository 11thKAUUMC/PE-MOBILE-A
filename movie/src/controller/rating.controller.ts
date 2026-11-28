import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseIntPipe,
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
import { AuthGuard } from '../guard/auth.guard';
import { CreateRatingDto, UpdateRatingDto } from '../dto/rating-write.dto';
import { RatingService } from '../service/rating.service';

const idSchema = { type: 'integer', example: 1 };
const ratingExample = {
  ratingId: 1,
  movieId: 550,
  score: 5,
  comment: '다시 보고 싶은 영화입니다.',
  createdAt: '2026-11-21T00:00:00.000Z',
  updatedAt: '2026-11-21T00:00:00.000Z',
};

@ApiTags('평점')
@Controller()
export class RatingController {
  constructor(private readonly ratingService: RatingService) {}

  @Get('members/:memberId/ratings')
  @ApiOperation({ summary: '회원별 평점을 최신순으로 조회' })
  @ApiParam({ name: 'memberId', schema: idSchema })
  @ApiJsonResponse(200, '회원의 평점 목록', [ratingExample])
  @ApiErrors(400, '회원 ID 형식 오류', 'invalidId')
  @ApiErrors(404, '회원 없음', 'publicMemberMissing')
  getMemberRatings(@Param('memberId', ParseIntPipe) memberId: number) {
    return this.ratingService.getRatingsByMember(memberId);
  }

  @Post('ratings')
  @UseGuards(AuthGuard)
  @ApiAuthenticated()
  @ApiOperation({ summary: '영화에 별점과 후기 등록' })
  @ApiSuccess(201, '평점을 등록했습니다.', ratingExample)
  @ApiErrors(400, '입력 형식 오류', 'invalidScore')
  @ApiErrors(404, '회원 없음', 'memberMissing')
  @ApiErrors(409, '같은 영화에 평점 중복', 'ratingDuplicate')
  async create(@LoginMember() memberId: number, @Body() dto: CreateRatingDto) {
    return {
      isSuccess: true,
      code: 'COMMON201',
      message: '평점을 등록했습니다.',
      result: await this.ratingService.create(memberId, dto),
    };
  }

  @Patch('ratings/:ratingId')
  @UseGuards(AuthGuard)
  @ApiAuthenticated()
  @ApiOperation({ summary: '내가 작성한 평점과 후기 수정' })
  @ApiParam({ name: 'ratingId', schema: idSchema })
  @ApiSuccess(200, '평점을 수정했습니다.', { ...ratingExample, score: 4 })
  @ApiErrors(400, '평점 ID 또는 입력 형식 오류', 'invalidId')
  @ApiErrors(403, '다른 회원이 작성한 평점', 'ratingForbidden')
  @ApiErrors(404, '평점 없음', 'ratingMissing')
  async update(
    @LoginMember() memberId: number,
    @Param('ratingId', ParseIntPipe) ratingId: number,
    @Body() dto: UpdateRatingDto,
  ) {
    const result = await this.ratingService.update(memberId, ratingId, dto);
    return {
      isSuccess: true,
      code: 'COMMON200',
      message: '평점을 수정했습니다.',
      result,
    };
  }

  @Delete('ratings/:ratingId')
  @UseGuards(AuthGuard)
  @ApiAuthenticated()
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: '내가 작성한 평점 삭제' })
  @ApiParam({ name: 'ratingId', schema: idSchema })
  @ApiSuccess(200, '평점을 삭제했습니다.', null)
  @ApiErrors(400, '평점 ID 형식 오류', 'invalidId')
  @ApiErrors(403, '다른 회원이 작성한 평점', 'ratingForbidden')
  @ApiErrors(404, '평점 없음', 'ratingMissing')
  async delete(
    @LoginMember() memberId: number,
    @Param('ratingId', ParseIntPipe) ratingId: number,
  ) {
    await this.ratingService.delete(memberId, ratingId);
    return {
      isSuccess: true,
      code: 'COMMON200',
      message: '평점을 삭제했습니다.',
      result: null,
    };
  }
}
