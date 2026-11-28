import { applyDecorators } from '@nestjs/common';
import { ApiBearerAuth, ApiResponse } from '@nestjs/swagger';

export const movieIdSchema = {
  type: 'integer' as const,
  minimum: 1,
  maximum: Number.MAX_SAFE_INTEGER,
  example: 550,
};

export const favoriteExample = {
  favoriteId: 1,
  movieId: 550,
  createdAt: '2026-11-21T00:00:00.000Z',
};

const errors = {
  invalid: ['COMMON400', '영화 ID는 양수여야 합니다.'],
  invalidEmail: ['COMMON400', '올바른 이메일 형식이 아닙니다.'],
  invalidLogin: ['COMMON400', '이메일 형식이 올바르지 않습니다.'],
  invalidNickname: ['COMMON400', '닉네임은 2자 이상 12자 이하여야 합니다.'],
  invalidId: ['COMMON400', 'Validation failed (numeric string is expected)'],
  invalidScore: ['COMMON400', '별점은 1점 이상이어야 합니다.'],
  invalidCredentials: [
    'AUTH401_1',
    '이메일 또는 비밀번호가 올바르지 않습니다.',
  ],
  noToken: ['AUTH401_2', '로그인이 필요한 요청입니다.'],
  invalidToken: ['AUTH401_3', '유효하지 않은 토큰입니다.'],
  expiredToken: ['AUTH401_4', '토큰이 만료되었습니다. 다시 로그인해주세요.'],
  memberMissing: ['MEMBER404_1', '해당 회원을 찾을 수 없습니다.'],
  favoriteMissing: ['FAVORITE404_1', '즐겨찾기한 영화를 찾을 수 없습니다.'],
  favoriteDuplicate: ['FAVORITE409_1', '이미 이 영화를 즐겨찾기하셨습니다.'],
  publicMemberMissing: ['COMMON404', '존재하지 않는 유저입니다.'],
  ratingMissing: ['RATING404_1', '해당 평점을 찾을 수 없습니다.'],
  ratingForbidden: [
    'RATING403_1',
    '본인이 작성한 평점만 수정하거나 삭제할 수 있습니다.',
  ],
  emailDuplicate: ['MEMBER4091', '이미 사용 중인 이메일입니다.'],
  nicknameDuplicate: ['MEMBER4092', '이미 사용 중인 닉네임입니다.'],
  myNicknameDuplicate: ['MEMBER409_1', '이미 사용 중인 닉네임입니다.'],
  ratingDuplicate: ['RATING409_1', '이미 이 영화에 평점을 남기셨습니다.'],
} as const;

export function ApiAuthenticated() {
  return applyDecorators(
    ApiBearerAuth(),
    ApiErrors(
      401,
      'Bearer 토큰 누락, 검증 실패 또는 만료',
      'noToken',
      'invalidToken',
      'expiredToken',
    ),
  );
}

export function ApiSuccess(
  status: 200 | 201,
  message: string,
  result: unknown,
) {
  return ApiJsonResponse(status, message, {
    isSuccess: true,
    code: `COMMON${status}`,
    message,
    result,
  });
}

export function ApiJsonResponse(
  status: 200 | 201,
  description: string,
  example: unknown,
) {
  return ApiResponse({
    status,
    description,
    content: { 'application/json': { example } },
  });
}

export function ApiErrors(
  status: 400 | 401 | 403 | 404 | 409,
  description: string,
  ...cases: (keyof typeof errors)[]
) {
  const examples = Object.fromEntries(
    cases.map((key) => {
      const [code, message] = errors[key];
      return [
        code,
        {
          summary: code,
          value: { isSuccess: false, code, message, result: null },
        },
      ];
    }),
  );
  return ApiResponse({
    status,
    description,
    content: { 'application/json': { examples } },
  });
}
