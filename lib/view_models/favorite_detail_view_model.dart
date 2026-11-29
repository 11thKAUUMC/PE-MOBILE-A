import 'package:flutter/foundation.dart';

import '../core/session/session_guard.dart';
import '../core/utils/safe_notify.dart';
import '../data/models/common_response.dart';
import '../data/models/rating_request.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/movie_record_api_service.dart';
import 'load_phase.dart';
import 'my_ratings_view_model.dart';

class FavoriteDetailViewModel extends ChangeNotifier with SafeNotify {
  FavoriteDetailViewModel(
    this.movieId,
    this._favorites,
    this._records,
    this._guard,
  );

  final int movieId;
  final FavoriteApiService _favorites;
  final MovieRecordApiService _records;
  final SessionGuard _guard;

  LoadPhase phase = LoadPhase.idle;
  bool isFavorite = false;
  bool isSaving = false;
  String? writeError;
  bool _checkBeforeWrite = false;

  bool _current(int generation) => !isDisposed && _guard.allows(generation);

  Future<void> load() async {
    final session = _guard.snapshot();
    if (!session.ok || isDisposed || phase == LoadPhase.loading || isSaving) {
      return;
    }
    phase = LoadPhase.loading;
    notifyIfAlive();
    try {
      await _readStatus(session.generation);
    } catch (_) {
      if (_current(session.generation)) phase = LoadPhase.error;
    } finally {
      if (_current(session.generation)) notifyIfAlive();
    }
  }

  Future<void> _readStatus(int generation) async {
    final result = await _favorites.checkFavorite(movieId);
    if (!_current(generation)) return;
    isFavorite = result.isFavorite;
    _checkBeforeWrite = false;
    phase = LoadPhase.success;
  }

  Future<String?> toggle() async {
    final session = _guard.snapshot();
    final generation = session.generation;
    if (!session.ok || isDisposed || phase != LoadPhase.success || isSaving) {
      return null;
    }
    final wasFavorite = isFavorite;
    isSaving = true;
    writeError = null;
    notifyIfAlive();
    try {
      if (_checkBeforeWrite) {
        await _readStatus(generation);
        return _notice(generation, '즐겨찾기 상태를 다시 확인했어요.');
      }
      if (wasFavorite) {
        await _favorites.deleteFavorite(movieId);
      } else {
        await _favorites.addFavorite(movieId);
      }
      if (!_current(generation)) return null;
      isFavorite = !wasFavorite;
      return isFavorite ? '즐겨찾기에 추가했습니다.' : '즐겨찾기에서 해제했습니다.';
    } on MovieLogException catch (error) {
      final needsSync = switch ((error.status, error.code)) {
        (409, 'FAVORITE409_1') when !wasFavorite => true,
        (404, 'FAVORITE404_1') when wasFavorite => true,
        _ => false,
      };
      if (needsSync && _current(generation)) {
        _checkBeforeWrite = true;
        try {
          await _readStatus(generation);
          return _notice(generation, '즐겨찾기 상태를 다시 확인했어요.');
        } catch (_) {
          return _failed(generation, '즐겨찾기 상태를 확인하지 못했어요. 다시 시도해 주세요.');
        }
      }
      if (error.status == null || error.status! >= 500) {
        _checkBeforeWrite = true;
      }
      return _failed(
        generation,
        error.code == 'MEMBER404_1'
            ? '회원 정보를 찾을 수 없어요.'
            : '저장하지 못했습니다. 다시 시도해 주세요.',
      );
    } catch (_) {
      _checkBeforeWrite = true;
      return _failed(generation, '저장하지 못했습니다. 다시 시도해 주세요.');
    } finally {
      if (_current(generation)) {
        isSaving = false;
        notifyIfAlive();
      }
    }
  }

  String? _notice(int generation, String text) =>
      _current(generation) ? text : null;

  String? _failed(int generation, String text) {
    if (!_current(generation)) return null;
    writeError = text;
    return text;
  }

  Future<void> saveRating(
    MyRatingsViewModel ratings,
    TmdbMovieDto movie,
    RatingInput input,
    bool addToFavorites,
  ) async {
    final session = _guard.snapshot();
    final generation = session.generation;
    if (!session.ok || isDisposed || isSaving || phase != LoadPhase.success) {
      throw const MovieLogException('즐겨찾기 상태를 확인한 뒤 다시 시도해 주세요.');
    }

    isSaving = true;
    notifyIfAlive();
    try {
      if (isFavorite) {
        await ratings.createRating(movie, input);
      } else {
        await ratings.createMovieRecord(
          _records,
          movie,
          input,
          addToFavorites: addToFavorites,
        );
        if (_current(generation) && addToFavorites) isFavorite = true;
      }
      if (_current(generation)) {
        try {
          await _readStatus(generation);
        } catch (_) {
          _checkBeforeWrite = true;
        }
      }
    } on MovieLogException catch (error) {
      if (_current(generation) && error.code == 'FAVORITE409_1') {
        _checkBeforeWrite = true;
        try {
          await _readStatus(generation);
        } catch (_) {
          // The conflict still needs to be reported if status cannot be refreshed.
        }
      }
      rethrow;
    } finally {
      if (_current(generation)) {
        isSaving = false;
        notifyIfAlive();
      }
    }
  }
}
