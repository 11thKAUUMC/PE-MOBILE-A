import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/network/api_error.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/favorite_api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/load_phase.dart';
import '../view_models/movie_list_view_model.dart';
import '../view_models/paged_movies_view_model.dart';
import '../widgets/common_app_bar.dart';
import '../widgets/movie_page_footer.dart';
import '../widgets/movie_result_card.dart';
import 'genre_chips.dart';
import 'genre_filter_sheet.dart';
import 'movie_list_empty.dart';
import 'movie_list_error.dart';
import 'movie_list_loading.dart';

class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  final _scrollController = ScrollController();
  Set<int> _favoriteMovieIds = const {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFavoriteMovieIds();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final viewModel = context.read<PagedMoviesViewModel>();
    if (viewModel.loadMoreError != null ||
        viewModel.isLoadingMore ||
        !viewModel.hasMore ||
        viewModel.phase != LoadPhase.ready) {
      return;
    }
    if (_scrollController.position.extentAfter < 480) {
      viewModel.loadNextPage();
    }
  }

  Future<void> _loadFavoriteMovieIds() async {
    final FavoriteApiService api;
    try {
      api = context.read<FavoriteApiService>();
    } on ProviderNotFoundException {
      return;
    }
    try {
      final favorites = await api.fetchMyFavorites();
      if (!mounted) return;
      setState(() {
        _favoriteMovieIds = favorites.map((item) => item.movieId).toSet();
      });
    } on DioException catch (error) {
      if (!mounted) return;
      if (isSessionAuthError(apiErrorCode(error))) {
        await context.read<AuthViewModel>().expireSession();
      }
    }
  }

  Future<void> _openMovie(TmdbMovieDto movie) async {
    await context.push('/movies/${movie.id}', extra: movie);
    if (!mounted) return;
    await _loadFavoriteMovieIds();
  }

  Future<void> _applyGenres(List<int> genreIds) async {
    context.read<MovieListViewModel>().selectGenres(genreIds);
    await context.read<PagedMoviesViewModel>().loadInitial(genreIds: genreIds);
  }

  @override
  Widget build(BuildContext context) {
    final genresViewModel = context.watch<MovieListViewModel>();
    final moviesViewModel = context.watch<PagedMoviesViewModel>();
    final canChangeGenre =
        moviesViewModel.phase != LoadPhase.loading &&
        !moviesViewModel.isLoadingMore;

    return Scaffold(
      appBar: CommonAppBar(
        title: '영화',
        actions: [
          IconButton(
            tooltip: '장르 다중 선택',
            onPressed: !canChangeGenre
                ? null
                : () => _openGenreSheet(genresViewModel),
            icon: const Icon(Icons.filter_list),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GenreChips(
                  genres: genresViewModel.genres,
                  selectedGenreIds: genresViewModel.selectedGenreIds,
                  enabled: canChangeGenre,
                  onSelected: (genreId) {
                    _applyGenres(genreId == null ? const [] : [genreId]);
                  },
                ),
              ),
              TextButton(
                onPressed: () => context.push('/movies/search'),
                child: Text(
                  '검색',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.violet,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          Expanded(child: _buildBody(genresViewModel, moviesViewModel)),
        ],
      ),
    );
  }

  Widget _buildBody(
    MovieListViewModel genresViewModel,
    PagedMoviesViewModel moviesViewModel,
  ) {
    final movies = moviesViewModel.movies;
    final phase = moviesViewModel.phase;

    if ((phase == LoadPhase.idle || phase == LoadPhase.loading) &&
        movies.isEmpty) {
      return const MovieListLoading();
    }

    if (phase == LoadPhase.error && movies.isEmpty) {
      return MovieListError(
        message: moviesViewModel.errorMessage ?? MovieListError.defaultMessage,
        onRetry: () => moviesViewModel.loadInitial(
          genreIds: genresViewModel.selectedGenreIds,
        ),
      );
    }

    if (phase == LoadPhase.empty && movies.isEmpty) {
      return const MovieListEmpty();
    }

    return RefreshIndicator(
      onRefresh: () => moviesViewModel.loadInitial(
        genreIds: context.read<MovieListViewModel>().selectedGenreIds,
      ),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: movies.length + 1,
        itemBuilder: (context, index) {
          if (index == movies.length) {
            return MoviePageFooter(
              viewModel: moviesViewModel,
              showLoadMoreButton: false,
              buttonRadius: 24,
              padding: const EdgeInsets.only(top: 8),
            );
          }
          final movie = movies[index];
          return MovieResultCard(
            title: movie.title,
            subtitle: 'TMDB 영화 ID ${movie.id}',
            posterPath: movie.posterPath,
            isFavorite: _favoriteMovieIds.contains(movie.id),
            onTap: () => _openMovie(movie),
          );
        },
      ),
    );
  }

  Future<void> _openGenreSheet(MovieListViewModel viewModel) async {
    final selected = await showGenreFilterSheet(
      context: context,
      genres: viewModel.genres,
      initiallySelected: viewModel.selectedGenreIds,
    );
    if (!mounted || selected == null) return;
    await _applyGenres(selected);
  }
}
