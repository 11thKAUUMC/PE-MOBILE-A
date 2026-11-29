import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_error.dart';
import '../data/models/movie_record.dart';
import '../data/models/rating_request.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/movie_record_api_service.dart';
import '../data/services/rating_api_service.dart';
import 'auth_view_model.dart';
import 'session_ratings_store.dart';
import 'submit_status.dart';

class MovieDetailViewModel extends ChangeNotifier {
  MovieDetailViewModel(
    this._ratingService,
    this._auth,
    this._store,
    this.movie,
    this._movieRecordApi,
  );

  final RatingApiService _ratingService;
  final AuthViewModel _auth;
  final SessionRatingsStore _store;
  final TmdbMovieDto movie;
  final MovieRecordApiService _movieRecordApi;
  SubmitStatus submitStatus = SubmitStatus.idle;
  String? submitMessage;
  bool dismissSubmitDialog = false;
  bool sessionCleared = false;
  bool _disposed = false;

  bool get canRate => _auth.status == AuthStatus.signedIn;

  Future<void> submitRating({
    required int score,
    String? comment,
    required bool useMovieRecord,
    required bool addToFavorites,
  }) async {
    if (_auth.status != AuthStatus.signedIn) {
      submitStatus = SubmitStatus.error;
      submitMessage = '먼저 로그인해 주세요.';
      dismissSubmitDialog = false;
      sessionCleared = false;
      notifyListeners();
      return;
    }
    if (submitStatus == SubmitStatus.submitting) return;
    submitStatus = SubmitStatus.submitting;
    submitMessage = null;
    dismissSubmitDialog = false;
    sessionCleared = false;
    final version = _auth.sessionVersion;
    notifyListeners();
    try {
      if (useMovieRecord) {
        final created = await _movieRecordApi.create(
          CreateMovieRecordRequest(
            movieId: movie.id,
            score: score,
            comment: comment,
            addToFavorites: addToFavorites,
          ),
        );
        if (_disposed || version != _auth.sessionVersion) return;
        _store.upsert(created.rating);
      } else {
        final created = await _ratingService.createRating(
          CreateRatingRequest(
            movieId: movie.id,
            score: score,
            comment: comment,
          ),
        );
        if (_disposed || version != _auth.sessionVersion) return;
        _store.upsert(created);
      }
      submitStatus = SubmitStatus.success;
    } on DioException catch (error) {
      if (_disposed || version != _auth.sessionVersion) return;
      final code = apiErrorCode(error);
      if (isSessionAuthError(code)) {
        sessionCleared = true;
        await _auth.expireSession();
        return;
      }
      submitStatus = SubmitStatus.error;
      dismissSubmitDialog =
          code == 'RATING409_1' ||
          code == 'FAVORITE409_1' ||
          code == 'MEMBER404_1';
      submitMessage = _submitErrorMessage(error, code);
    }
    if (!_disposed) notifyListeners();
  }

  String _submitErrorMessage(DioException error, String? code) {
    switch (code) {
      case 'FAVORITE409_1':
        return '이미 즐겨찾기에 등록된 영화입니다.';
      case 'MEMBER404_1':
        return '회원 정보를 찾을 수 없습니다.';
      case 'RATING409_1':
      case 'COMMON400':
        return writeErrorMessage(error);
    }
    if (error.response == null) {
      return '네트워크 연결을 확인해 주세요.';
    }
    return writeErrorMessage(error);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
