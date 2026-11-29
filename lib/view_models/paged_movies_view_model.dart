import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';

class PagedMoviesViewModel extends ChangeNotifier with SafeNotify {
  PagedMoviesViewModel(this._service, {this.search = false});

  final TmdbMovieService _service;
  final bool search;

  LoadPhase phase = LoadPhase.idle;
  List<TmdbMovieDto> movies = const [];
  List<TmdbGenreDto> genres = const [];
  List<int> selectedGenreIds = const [];
  bool isLoadingMore = false;
  bool loadMoreError = false;
  String query = '';
  int _generation = 0;
  int _nextPage = 1;
  int _totalPages = 0;
  bool _loadingGenres = false;

  bool get hasMore => _nextPage <= _totalPages;
  bool _current(int generation) => !isDisposed && generation == _generation;

  Future<void> loadGenres() async {
    if (isDisposed || _loadingGenres || genres.isNotEmpty) return;
    _loadingGenres = true;
    try {
      final result = await _service.fetchGenres();
      if (!isDisposed) genres = result;
    } catch (_) {
      // Movies can still be browsed when the genre list is unavailable.
    } finally {
      _loadingGenres = false;
      notifyIfAlive();
    }
  }

  Future<void> selectGenres(List<int> ids) async {
    if (listEquals(selectedGenreIds, ids)) return;
    selectedGenreIds = List.unmodifiable(ids);
    await loadInitial();
  }

  void prepareQuery(String input) {
    final next = input.trim();
    if (next == query) return;
    query = next;
    _reset(LoadPhase.idle);
    notifyIfAlive();
  }

  Future<void> submitQuery(String input) async {
    prepareQuery(input);
    if (query.isEmpty ||
        phase == LoadPhase.loading ||
        phase == LoadPhase.success ||
        phase == LoadPhase.empty) {
      return;
    }
    await loadInitial();
  }

  void _reset(LoadPhase nextPhase) {
    _generation++;
    movies = const [];
    phase = nextPhase;
    _nextPage = 1;
    _totalPages = 0;
    isLoadingMore = false;
    loadMoreError = false;
  }

  Future<void> loadInitial() async {
    if (isDisposed || (search && query.isEmpty)) return;
    _reset(LoadPhase.loading);
    final generation = _generation;
    notifyIfAlive();
    try {
      final page = await _requestPage(1);
      if (!_current(generation)) return;
      _applyPage(page, 1);
      phase = movies.isEmpty ? LoadPhase.empty : LoadPhase.success;
    } catch (_) {
      if (_current(generation)) phase = LoadPhase.error;
    } finally {
      if (_current(generation)) notifyIfAlive();
    }
  }

  Future<void> loadNextPage() async {
    if (isDisposed || phase != LoadPhase.success || !hasMore || isLoadingMore) {
      return;
    }
    final generation = _generation;
    final next = _nextPage;
    isLoadingMore = true;
    loadMoreError = false;
    notifyIfAlive();
    try {
      final page = await _requestPage(next);
      if (_current(generation)) _applyPage(page, next);
    } catch (_) {
      if (_current(generation)) loadMoreError = true;
    } finally {
      if (_current(generation)) {
        isLoadingMore = false;
        notifyIfAlive();
      }
    }
  }

  Future<TmdbMoviePageDto> _requestPage(int number) => search
      ? _service.searchMovies(query: query, page: number)
      : _service.discoverMovies(page: number, genreIds: selectedGenreIds);

  void _applyPage(TmdbMoviePageDto page, int requestedPage) {
    final ids = movies.map((movie) => movie.id).toSet();
    movies = List.unmodifiable([
      ...movies,
      for (final movie in page.results)
        if (ids.add(movie.id)) movie,
    ]);
    _totalPages = page.results.isEmpty
        ? requestedPage
        : math.min(page.totalPages, 500);
    _nextPage = requestedPage + 1;
  }
}
