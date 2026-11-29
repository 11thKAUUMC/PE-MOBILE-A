import 'dart:async';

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
import '../view_models/paged_movies_view_model.dart';
import '../widgets/common_app_bar.dart';
import '../widgets/movie_page_footer.dart';
import '../widgets/movie_result_card.dart';
import '../widgets/movielog_button.dart';

class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key, required this.onOpenMovie});

  final Future<void> Function(TmdbMovieDto movie) onOpenMovie;

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final text = TextEditingController();
  Timer? _debounce;

  String submittedQuery = '';
  String? inputError;
  Set<int> _favoriteMovieIds = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFavoriteMovieIds();
    });
  }

  Future<void> _loadFavoriteMovieIds() async {
    try {
      final favorites = await context
          .read<FavoriteApiService>()
          .fetchMyFavorites();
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
    await widget.onOpenMovie(movie);
    if (!mounted) return;
    await _loadFavoriteMovieIds();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _submit(value, fromInput: true);
    });
  }

  void _submit(String value, {bool fromInput = false}) {
    final query = value.trim();
    if (query.isEmpty) {
      if (!fromInput) {
        setState(() => inputError = '검색어를 입력합니다.');
      }
      return;
    }

    setState(() {
      inputError = null;
      submittedQuery = query;
    });
    if (!fromInput) FocusScope.of(context).unfocus();
    context.read<PagedMoviesViewModel>().loadInitial(query: query);
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/movies');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(title: '영화 검색', centerTitle: true, onBack: _goBack),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: text,
                          textInputAction: TextInputAction.search,
                          onChanged: _onChanged,
                          onSubmitted: _submit,
                          decoration: const InputDecoration(
                            hintText: '검색어',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _submit(text.text),
                        child: Text(
                          '검색',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.violet,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (inputError != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      inputError!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Consumer<PagedMoviesViewModel>(
              builder: (context, viewModel, _) {
                if (viewModel.phase == LoadPhase.idle) {
                  return const SizedBox.shrink();
                }
                if (viewModel.phase == LoadPhase.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (viewModel.phase == LoadPhase.error) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          viewModel.errorMessage ?? '조회 오류입니다.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        MovieLogButton(
                          label: '다시 시도',
                          onPressed: () =>
                              viewModel.loadInitial(query: submittedQuery),
                        ),
                      ],
                    ),
                  );
                }
                if (viewModel.phase == LoadPhase.empty) {
                  return const Center(child: Text('검색 결과가 없습니다.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: viewModel.movies.length + 1,
                  itemBuilder: (context, index) {
                    if (index == viewModel.movies.length) {
                      return MoviePageFooter(
                        viewModel: viewModel,
                        loadMoreLabel: '검색 결과 더 보기',
                        buttonRadius: 24,
                        endMessage: '',
                        padding: const EdgeInsets.only(top: 8),
                      );
                    }
                    final movie = viewModel.movies[index];
                    return MovieResultCard(
                      title: movie.title,
                      subtitle: 'TMDB 영화 ID ${movie.id}',
                      posterPath: movie.posterPath,
                      isFavorite: _favoriteMovieIds.contains(movie.id),
                      onTap: () => _openMovie(movie),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
