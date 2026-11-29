# 9주차 FE 검증 기록

## Figma 대조

워크북 [Figma 원본](https://www.figma.com/design/rTipLLYr4PJObjjiaFTWso?node-id=3594-21)과 Android 화면을 대조했다. 세로 카드, 포스터 비율, 북마크와 오류 박스, 검색창, 페이지 버튼, 평점 Dialog를 맞췄다. 영화 제목과 포스터는 실제 TMDB 데이터를 표시한다. 영화 목록의 오른쪽 메뉴에서 더 보기와 무한 스크롤을 바꿀 수 있다.

## Required Mission

| 검증 항목 | 결과 |
| --- | --- |
| 북마크 등록·해제 | [등록·해제 영상](evidence/01-bookmark-toggle.mp4). 상세의 북마크 아이콘과 Snackbar가 바뀐다. [등록 전](evidence/18-bookmark-unselected.png), [등록 후](evidence/19-bookmark-selected.png), [오류](evidence/20-bookmark-error.png) |
| 마이 → 내 즐겨찾기 | [마이페이지](evidence/17-profile-favorites-entry.png), [목록](evidence/03-account-a.png), [빈 목록](evidence/04-favorites-empty.png), [목록 오류](evidence/05-favorites-error.png), [TMDB 상세 한 건 실패](evidence/02-favorites-partial.png) |
| 상세에서 해제하고 목록으로 복귀 | [목록 갱신 영상](evidence/02-favorites-return.mp4). 돌아오면 해제한 영화가 목록에서 사라진다. |
| 영화 목록 더 보기와 재시도 | [재시도 영상](evidence/03-discover-retry.mp4), [첫 페이지](evidence/10-discover-first.png), [추가 조회 오류](evidence/11-discover-retry.png), [재시도 결과](evidence/12-discover-next.png), [Android 요청 로그](evidence/android-page-requests.txt). 연결을 끊어 page 2를 실패시켰다. 다시 연결한 뒤 같은 page 2를 요청해 20개에서 40개로 늘었다. |
| 영화 검색 | [검색에서 상세 이동 영상](evidence/04-search-to-detail.mp4), [검색 결과](evidence/07-search-results.png), [결과 없음](evidence/08-search-empty.png), [조회 오류](evidence/13-search-error.png). [검색 결과 더 보기](evidence/21-search-more.png)를 눌러 page 2의 200 응답을 확인했다. |
| 로그아웃과 계정 전환 | [계정 A 목록](evidence/03-account-a.png), [계정 B 목록](evidence/06-account-b.png). 계정 B에 계정 A의 파이트 클럽이 표시되지 않았다. |
| 장르·검색어 변경과 화면 이탈 | [회귀 테스트](../../test/week09_test.dart). 늦게 도착한 이전 성공·실패와 dispose 뒤 응답이 현재 목록을 바꾸지 않는지 확인했다. |

## Challenge Mission

- **A. 500ms 자동 검색** [검색 영상](evidence/04-search-to-detail.mp4). 검색어를 입력하면 제출 버튼을 누르기 전에도 결과가 나타난다. 검색 버튼과 키보드 제출도 사용할 수 있다.
- **B. 무한 스크롤** [무한 스크롤 영상](evidence/05-infinite-scroll.mp4), [3페이지 조회 결과](evidence/14-infinite-scroll.png). 영화 목록 오른쪽 메뉴에서 ‘무한 스크롤’을 선택하면 목록 하단에서 다음 페이지를 요청한다.
- **C. 평점과 즐겨찾기 통합 저장** [저장 영상](evidence/06-rating-and-bookmark.mp4), [Dialog](evidence/15-rating-dialog.png), [저장 결과](evidence/16-rating-saved.png). 인터스텔라에 별점을 선택하고 즐겨찾기를 함께 저장했다. 성공 Snackbar가 표시되고 북마크가 채워졌다.

## 실행 결과

- `flutter analyze --no-pub` 통과. 저장소의 기존 테스트와 9주차 회귀 테스트 30개 통과. 별도 실행 옵션이 필요한 이전 주차 실서버 테스트 4개는 기본 실행에서 건너뛰었다.
- Android arm64 디버그 APK와 웹 디버그 빌드 성공. Android 에뮬레이터에서 두 테스트 계정으로 화면을 확인했다.
- [실제 API 로그 화면](evidence/09-live-api.png)과 [텍스트](evidence/api-verification.txt). MovieLog v8 즐겨찾기 CRUD, `AUTH401_2/3`, `FAVORITE409_1`, `FAVORITE404_1`, 회원 간 목록 분리, 통합 저장 응답을 확인했다. `AUTH401_4`와 403의 세션 동작은 회귀 테스트에서 확인했다.
- [Android 요청 로그](evidence/android-page-requests.txt)는 요청 메서드·경로·페이지 번호와 응답 상태만 기록했다. 앱 화면과 영상은 에뮬레이터에서 캡처한 원본이다.
