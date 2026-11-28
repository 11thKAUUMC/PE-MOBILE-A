import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/core/network/movie_log_client.dart';
import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/data/models/common_response.dart';
import 'package:movielog/data/models/favorite_check_dto.dart';
import 'package:movielog/data/models/favorite_response_dto.dart';
import 'package:movielog/data/models/tmdb_movie_dto.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/movie_record_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';

TmdbMovieDto movie(int id) =>
    TmdbMovieDto(id: id, title: '영화 $id', posterPath: '/$id.jpg');

TmdbMoviePageDto page(int number, List<int> ids, {int total = 3}) =>
    TmdbMoviePageDto(
      page: number,
      totalPages: total,
      results: ids.map(movie).toList(),
    );

class _Tmdb extends TmdbMovieService {
  _Tmdb(super.dio);

  final requests = <({String query, List<int>? genres, int page})>[];
  final replies = <Completer<TmdbMoviePageDto>>[];
  final details = <int>[];
  final detailReplies = <Completer<TmdbMovieDto>>[];

  Future<TmdbMoviePageDto> _request(String query, List<int>? genres, int page) {
    requests.add((query: query, genres: genres, page: page));
    final reply = Completer<TmdbMoviePageDto>();
    replies.add(reply);
    return reply.future;
  }

  @override
  Future<TmdbMoviePageDto> discoverMovies({
    required int page,
    List<int>? genreIds,
  }) => _request('', genreIds, page);

  @override
  Future<TmdbMoviePageDto> searchMovies({
    required String query,
    required int page,
  }) => _request(query, null, page);

  @override
  Future<TmdbMovieDto> fetchMovieDetail(int movieId) {
    details.add(movieId);
    final reply = Completer<TmdbMovieDto>();
    detailReplies.add(reply);
    return reply.future;
  }
}

class _Favorites extends FavoriteApiService {
  _Favorites(super.dio);

  bool status = false;
  int checks = 0;
  int writes = 0;
  MovieLogException? writeError;
  Future<FavoriteCheckDto>? pendingCheck;

  @override
  Future<List<FavoriteResponseDto>> fetchMyFavorites() async => [
    for (var id = 1; id <= 6; id++)
      FavoriteResponseDto(
        favoriteId: id * 10,
        movieId: id,
        createdAt: DateTime(2026),
      ),
  ];

  @override
  Future<FavoriteCheckDto> checkFavorite(int movieId) async {
    checks++;
    return pendingCheck ??
        FavoriteCheckDto(movieId: movieId, isFavorite: status);
  }

  @override
  Future<FavoriteResponseDto> addFavorite(int movieId) async {
    writes++;
    if (writeError case final error?) throw error;
    return FavoriteResponseDto(
      favoriteId: 100,
      movieId: movieId,
      createdAt: DateTime(2026),
    );
  }

  @override
  Future<void> deleteFavorite(int movieId) async {
    writes++;
    if (writeError case final error?) throw error;
  }
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  late Dio dio;
  late _Tmdb tmdb;
  late _Favorites api;
  late int generation;
  late SessionGuard guard;

  setUp(() {
    dio = Dio();
    addTearDown(dio.close);
    tmdb = _Tmdb(dio);
    api = _Favorites(dio);
    generation = 1;
    guard = SessionGuard(() => (generation: generation, ok: true));
  });

  test('다음 페이지 실패 후 같은 페이지를 재시도하고 영화 ID 중복을 제거한다', () async {
    final vm = PagedMoviesViewModel(tmdb);
    addTearDown(vm.dispose);
    final first = vm.loadInitial();
    tmdb.replies.last.complete(page(1, [1, 2]));
    await first;
    final failed = vm.loadNextPage();
    await vm.loadNextPage();
    expect(tmdb.requests.map((request) => request.page), [1, 2]);
    expect(vm.movies.map((movie) => movie.id), [1, 2]);
    tmdb.replies.last.completeError(StateError('offline'));
    await failed;
    expect(vm.loadMoreError, isTrue);
    final retry = vm.loadNextPage();
    tmdb.replies.last.complete(page(2, [2, 3, 3], total: 2));
    await retry;
    expect(tmdb.requests.map((request) => request.page), [1, 2, 2]);
    expect(vm.movies.map((movie) => movie.id), [1, 2, 3]);
    expect(vm.hasMore, isFalse);
  });

  test('장르 변경 중 늦게 실패한 이전 페이지가 새 장르 상태를 바꾸지 않는다', () async {
    final vm = PagedMoviesViewModel(tmdb);
    addTearDown(vm.dispose);
    final first = vm.loadInitial();
    tmdb.replies.last.complete(page(1, [1]));
    await first;
    final old = vm.loadNextPage();
    final oldReply = tmdb.replies.last;
    final filtered = vm.selectGenres([28, 12]);
    expect(vm.movies, isEmpty);
    expect(vm.isLoadingMore, isFalse);
    expect(tmdb.requests.last.genres, [28, 12]);
    tmdb.replies.last.complete(page(1, [28]));
    await filtered;
    oldReply.completeError(StateError('late'));
    await old;
    expect(vm.movies.single.id, 28);
    expect(vm.loadMoreError, isFalse);
  });

  test('빈 검색어를 건너뛰고 검색어가 바뀌면 이전 응답을 무시한다', () async {
    final vm = PagedMoviesViewModel(tmdb, search: true);
    await vm.submitQuery('   ');
    expect(tmdb.requests, isEmpty);
    final old = vm.submitQuery(' old ');
    final oldReply = tmdb.replies.last;
    vm.prepareQuery(' new ');
    final next = vm.submitQuery(' new ');
    expect(tmdb.requests.last.query, 'new');
    expect(tmdb.requests.last.page, 1);
    tmdb.replies.last.complete(page(1, [42]));
    await next;
    oldReply.complete(page(1, [13]));
    await old;
    expect(vm.movies.single.id, 42);
    final pending = vm.loadNextPage();
    vm.dispose();
    tmdb.replies.last.complete(page(2, [99]));
    await pending;
    expect(vm.movies.single.id, 42);
  });

  test('TMDB 상세 동시 조회를 5건으로 제한하고 실패한 카드 한 장만 재조회한다', () async {
    final vm = FavoritesViewModel(api, tmdb, guard);
    addTearDown(vm.dispose);
    final load = vm.refresh();
    await flush();
    expect(tmdb.details, [1, 2, 3, 4, 5]);
    tmdb.detailReplies[1].completeError(StateError('missing'));
    for (final id in [1, 3, 4, 5]) {
      tmdb.detailReplies[id - 1].complete(movie(id));
    }
    await flush();
    expect(tmdb.details, [1, 2, 3, 4, 5, 6]);
    tmdb.detailReplies.last.complete(movie(6));
    await load;
    expect(vm.phase, LoadPhase.success);
    expect(vm.items.length, 6);
    expect(vm.items[1].needsRetry, isTrue);
    final retry = vm.retryMovie(2);
    expect(tmdb.details.last, 2);
    tmdb.detailReplies.last.complete(movie(2));
    await retry;
    expect(vm.items[1].movie?.id, 2);
  });

  test('409와 즐겨찾기 404는 GET으로 맞추고 회원 404와 구분한다', () async {
    final vm = FavoriteDetailViewModel(
      550,
      api,
      MovieRecordApiService(dio),
      guard,
    );
    addTearDown(vm.dispose);
    await vm.load();
    api.status = true;
    api.writeError = const MovieLogException(
      'duplicate',
      status: 409,
      code: 'FAVORITE409_1',
    );
    await vm.toggle();
    expect(vm.isFavorite, isTrue);
    api.status = false;
    api.writeError = const MovieLogException(
      'missing',
      status: 404,
      code: 'FAVORITE404_1',
    );
    await vm.toggle();
    expect(vm.isFavorite, isFalse);
    api.writeError = const MovieLogException(
      'member',
      status: 404,
      code: 'MEMBER404_1',
    );
    expect(await vm.toggle(), '회원 정보를 찾을 수 없어요.');
    expect(api.checks, 3);
    expect(api.writes, 3);
  });

  test('저장 실패 뒤 POST부터 반복하지 않고 세션 변경 뒤 응답을 반영하지 않는다', () async {
    final vm = FavoriteDetailViewModel(
      550,
      api,
      MovieRecordApiService(dio),
      guard,
    );
    addTearDown(vm.dispose);
    await vm.load();
    api.writeError = const MovieLogException('timeout');
    await vm.toggle();
    expect(vm.isFavorite, isFalse);
    final check = Completer<FavoriteCheckDto>();
    api.pendingCheck = check.future;
    final pending = vm.toggle();
    expect(api.writes, 1);
    generation++;
    check.complete(const FavoriteCheckDto(movieId: 550, isFavorite: true));
    expect(await pending, isNull);
    expect(vm.isFavorite, isFalse);
  });

  test('새 보호 경로와 MovieLog 호스트에만 JWT를 보낸다', () async {
    final client = createMovieLogClient(
      auth: AuthInterceptor(
        session: () => (token: 'test-token', version: 2),
        onExpired: (_) async {},
      ),
    );
    addTearDown(client.close);
    final seen = <RequestOptions>[];
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          seen.add(request);
          handler.resolve(Response(requestOptions: request, statusCode: 200));
        },
      ),
    );
    await client.get('/v8/favorites');
    await client.post('/v8/favorites');
    await client.get('/v8/favorites/550');
    await client.delete('/v8/favorites/550');
    await client.post('/v8/movie-records');
    await client.get('/v8/members/5/ratings');
    await client.get(
      'https://example.com/v8/favorites',
      options: Options(headers: {'authorization': 'Bearer accidental'}),
    );
    expect(
      seen.take(5).map((request) => request.headers['Authorization']),
      everyElement('Bearer test-token'),
    );
    expect(
      seen
          .skip(5)
          .every(
            (request) => !request.headers.keys.any(
              (key) => key.toLowerCase() == 'authorization',
            ),
          ),
      isTrue,
    );
  });
}
