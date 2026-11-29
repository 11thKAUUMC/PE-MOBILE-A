import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/models/tmdb_movie_dto.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/favorites_view_model.dart';
import '../view_models/load_phase.dart';
import '../widgets/common_app_bar.dart';
import '../widgets/movie_result_card.dart';
import '../widgets/movielog_button.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.onOpenMovie});

  final Future<void> Function(TmdbMovieDto movie) onOpenMovie;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  FavoritesViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewModel = context.read<FavoritesViewModel>();
    if (identical(_viewModel, viewModel)) return;
    _viewModel = viewModel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_viewModel, viewModel)) return;
      viewModel.refresh();
    });
  }

  void _openMovie(FavoritesViewModel viewModel, TmdbMovieDto movie) {
    widget.onOpenMovie(movie).whenComplete(() {
      if (!mounted) return;
      viewModel.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(
        title: '내 즐겨찾기',
        centerTitle: true,
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/my');
          }
        },
      ),
      body: Consumer<FavoritesViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.phase == LoadPhase.idle ||
              viewModel.phase == LoadPhase.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.phase == LoadPhase.empty) {
            return const _FavoritesEmpty();
          }

          if (viewModel.phase == LoadPhase.error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      viewModel.errorMessage ?? '즐겨찾기를 불러오지 못했습니다.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    MovieLogButton(
                      width: 180,
                      borderRadius: 24,
                      label: '다시 시도',
                      onPressed: viewModel.refresh,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: viewModel.refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: viewModel.items.length,
              itemBuilder: (context, index) {
                final item = viewModel.items[index];
                final movie = item.movie;
                if (movie == null) {
                  return MovieResultCard(
                    title: '영화 #${item.favorite.movieId}',
                    subtitle: 'TMDB 영화 ID ${item.favorite.movieId}',
                    showPlaceholder: true,
                    isFavorite: true,
                    note: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.errorMessage ?? '영화 정보를 불러오지 못했습니다.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              viewModel.retryItem(item.favorite.movieId),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor: AppColors.violet,
                          ),
                          child: const Text('정보 다시 불러오기'),
                        ),
                      ],
                    ),
                  );
                }

                return MovieResultCard(
                  title: movie.title,
                  subtitle: 'TMDB 영화 ID ${movie.id}',
                  posterPath: movie.posterPath,
                  isFavorite: true,
                  onTap: () => _openMovie(viewModel, movie),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _FavoritesEmpty extends StatelessWidget {
  const _FavoritesEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_border,
              size: 36,
              color: AppColors.violet,
            ),
            const SizedBox(height: 16),
            Text(
              '아직 즐겨찾기한 영화가 없습니다.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '영화 상세에서 북마크를 눌러보세요.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
