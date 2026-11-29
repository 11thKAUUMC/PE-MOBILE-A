import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/tmdb_genre_dto.dart';
import '../data/services/tmdb_movie_service.dart';

enum MovieListLoadStatus { idle, loading, success, empty, error }

class MovieListViewModel extends ChangeNotifier {
  MovieListViewModel(this._service);

  final TmdbMovieService _service;

  List<TmdbGenreDto> genres = const [];
  List<int> selectedGenreIds = const [];
  MovieListLoadStatus status = MovieListLoadStatus.idle;
  String? message;

  int _requestVersion = 0;
  bool _disposed = false;

  bool get isLoading =>
      status == MovieListLoadStatus.loading ||
      status == MovieListLoadStatus.idle;

  void selectGenres(List<int> genreIds) {
    selectedGenreIds = List<int>.unmodifiable(genreIds);
    if (!_disposed) notifyListeners();
  }

  void selectGenre(int? genreId) {
    selectGenres(genreId == null ? const [] : [genreId]);
  }

  Future<void> loadInitial() async {
    final version = ++_requestVersion;
    status = MovieListLoadStatus.loading;
    notifyListeners();

    try {
      final loaded = await _service.fetchGenres();
      if (_disposed || version != _requestVersion) return;
      genres = loaded;
      status = MovieListLoadStatus.success;
      message = null;
    } on DioException {
      if (_disposed || version != _requestVersion) return;
      status = MovieListLoadStatus.error;
      message = '장르를 불러오지 못했어요. 다시 시도해 주세요.';
    }

    if (!_disposed && version == _requestVersion) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}
