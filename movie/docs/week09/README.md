# 9주차 BE 실습과 미션

## 실행

`movie` 디렉터리에서 실행한다. Node.js 24.22.1에서 확인했다. 통합 테스트는 실행할 때마다 SQL.js 메모리 DB를 만든다.

```sh
npm ci
npm run build
npm run lint
npm exec -- tsc --noEmit
npm test -- --runInBand --verbose
npm run test:e2e -- --runInBand --verbose
```

MySQL에 [8주차 스키마](../week08/schema.sql)를 적용하고 서버를 실행하면 `/swagger-ui`에서 문서를 볼 수 있다. OpenAPI JSON은 `/swagger-ui-json`에서 내려받는다. 기존 주소 `/docs`와 `/docs-json`도 열린다.

## 실습 체크리스트

- [x] Swagger에 15개 API가 표시되는지 확인했다. 토큰이 필요한 10개에만 자물쇠가 나온다.
- [x] 회원가입과 로그인에 요청 예시를 넣었다. 즐겨찾기 등록에 요청 예시와 성공·실패 응답을 넣었다.
- [x] Swagger에서 로그인하고 Authorize에 토큰을 넣었다. 같은 요청을 두 번 실행해 `201 COMMON201`과 `409 FAVORITE409_1`을 확인했다.
- [x] 즐겨찾기 서비스 단위 테스트 2개, API 통합 테스트 4개를 작성했다.
- [x] 중복 검사를 뺐을 때 단위 테스트는 기대한 예외를 받지 못했고, 통합 테스트는 409 대신 500을 받아 실패했다. SQL.js에서 UNIQUE 제약 위반이 발생했고, 운영 예외 필터는 MySQL 오류 형식을 처리한다.
- [x] 중복 검사를 복구하고 다시 실행했다.

## 미션 기록

1. 평점과 내 정보 API에 설명, 입력 예시, 인증 조건, 오류 상태와 코드를 넣었다. 유저별 평점 조회는 공개이며 배열을 바로 반환한다. 내 즐겨찾기 조회·여부 조회·해제에는 Bearer 인증을 표시했다. 즐겨찾기 여부 조회에서 미등록 영화는 200과 `isFavorite: false`를 돌려준다.
2. 평점 서비스에서 같은 영화에 평점을 중복 등록할 때 `409 RATING409_1`, 다른 회원의 평점을 수정할 때 `403 RATING403_1`이 나오는지 확인했다. `POST /ratings` 통합 테스트는 토큰 없이 401, 토큰이 있으면 201과 입력한 점수를 검증한다.
3. 영화 550을 즐겨찾기에만 저장한 뒤, `addToFavorites: true`인 영화 기록을 요청했다. 즐겨찾기 중복으로 409가 발생한 뒤 평점 수가 그대로이고 기존 즐겨찾기가 한 건 남는지 확인했다. 트랜잭션을 빼고 다시 실행하니 평점이 한 건 남아 테스트가 실패했다. 트랜잭션을 복구한 뒤 단위 4개, 통합 8개를 다시 통과했다.

## 실습 인증

| 확인 내용 | 화면 |
| --- | --- |
| Swagger API 15개 목록 | [전체 목록](captures/01-swagger-list.png) |
| 즐겨찾기 등록 요청 예시 | [POST /favorites](captures/02-favorite-expanded.png) |
| Swagger에서 즐겨찾기 등록 및 재등록 | [201](captures/03-favorite-201.png) · [409](captures/04-favorite-409.png) |
| 서비스 단위 테스트 4개와 통합 테스트 8개 | [전체 통과](captures/05-tests-passed.png) |
| 즐겨찾기 중복 검사 제거 | [단위 테스트 실패](captures/06-favorite-unit-failure.png) · [통합 테스트 실패](captures/07-favorite-e2e-failure.png) |
| 평점 문서 | [POST /ratings](captures/08-rating-docs.png) |
| 영화 기록 트랜잭션 제거 | [롤백 테스트 실패](captures/09-rollback-failure.png) |
