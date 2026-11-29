import 'package:flutter/foundation.dart';

import '../core/session/session_guard.dart';
import '../core/utils/map_bounded.dart';
import '../core/utils/safe_notify.dart';
import '../data/models/favorite_list_item.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';

class FavoritesViewModel extends ChangeNotifier with SafeNotify {
  FavoritesViewModel(this._favorites, this._tmdb, this._guard);

  final FavoriteApiService _favorites;
  final TmdbMovieService _tmdb;
  final SessionGuard _guard;
  final _pendingCards = <int, Future<TmdbMovieDto?>>{};

  LoadPhase phase = LoadPhase.idle;
  List<FavoriteListItem> items = const [];

  bool isRetrying(int movieId) => _pendingCards.containsKey(movieId);

  bool _current(int generation) => !isDisposed && _guard.allows(generation);

  Future<void> refresh() async {
    final session = _guard.snapshot();
    final generation = session.generation;
    if (!session.ok || isDisposed || phase == LoadPhase.loading) return;
    phase = LoadPhase.loading;
    items = const [];
    notifyIfAlive();
    try {
      final favorites = await _favorites.fetchMyFavorites();
      if (!_current(generation)) return;
      await Future.wait(_pendingCards.values.toList());
      if (!_current(generation)) return;
      final ids = {for (final favorite in favorites) favorite.movieId}.toList();
      final movies = await mapBounded(ids, 5, (id) {
        if (!_current(generation)) return Future<TmdbMovieDto?>.value();
        return _fetchMovie(id);
      });
      if (!_current(generation)) return;
      final byId = {for (final movie in movies.nonNulls) movie.id: movie};
      items = [
        for (final favorite in favorites)
          FavoriteListItem(favorite: favorite, movie: byId[favorite.movieId]),
      ];
      phase = items.isEmpty ? LoadPhase.empty : LoadPhase.success;
    } catch (_) {
      if (_current(generation)) phase = LoadPhase.error;
    } finally {
      if (_current(generation)) notifyIfAlive();
    }
  }

  Future<void> retryMovie(int movieId) async {
    final session = _guard.snapshot();
    if (!session.ok ||
        isDisposed ||
        phase != LoadPhase.success ||
        isRetrying(movieId) ||
        _pendingCards.length >= 5) {
      return;
    }
    final request = _fetchMovie(movieId);
    _pendingCards[movieId] = request;
    notifyIfAlive();
    final movie = await request;
    _pendingCards.remove(movieId);
    if (!_current(session.generation) || phase != LoadPhase.success) return;
    if (movie != null) {
      items = [
        for (final item in items)
          if (item.movieId == movieId)
            FavoriteListItem(favorite: item.favorite, movie: movie)
          else
            item,
      ];
    }
    notifyIfAlive();
  }

  Future<TmdbMovieDto?> _fetchMovie(int movieId) async {
    try {
      return await _tmdb.fetchMovieDetail(movieId);
    } catch (_) {
      return null;
    }
  }
}
