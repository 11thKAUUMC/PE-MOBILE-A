import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/models/favorite_list_item.dart';
import '../theme/week09_style.dart';
import '../view_models/favorites_view_model.dart';
import '../view_models/load_phase.dart';
import '../widgets/favorite_button.dart';
import '../widgets/movie_archive_state.dart';
import '../widgets/movie_row_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  Future<void> _open(
    BuildContext context,
    FavoritesViewModel model,
    FavoriteListItem item,
  ) async {
    await context.push('/movies/${item.movieId}', extra: item.movie);
    if (context.mounted) await model.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<FavoritesViewModel>();
    return Scaffold(
      backgroundColor: Week09Style.background,
      appBar: Week09Style.appBar(
        '내 즐겨찾기',
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/my');
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: switch (model.phase) {
          LoadPhase.idle || LoadPhase.loading => const Center(
            child: CircularProgressIndicator(color: Week09Style.accent),
          ),
          LoadPhase.empty => const MovieArchiveState(
            message: '아직 즐겨찾기한 영화가 없습니다.',
            description: '영화 상세에서 북마크를 눌러보세요.',
            icon: BookmarkGlyph(),
            alignment: Alignment(0, -.3),
          ),
          LoadPhase.error => MovieArchiveState(
            message: '즐겨찾기를 불러오지 못했습니다.',
            onRetry: model.refresh,
          ),
          LoadPhase.success => RefreshIndicator(
            color: Week09Style.accent,
            onRefresh: model.refresh,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                Week09Style.pagePadding,
                26,
                Week09Style.pagePadding,
                24,
              ),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: model.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 18),
              itemBuilder: (context, index) {
                final item = model.items[index];
                return MovieRowCard(
                  key: ValueKey(item.movieId),
                  movieId: item.movieId,
                  movie: item.movie,
                  favorite: true,
                  onOpen: () => _open(context, model, item),
                  onRetry: item.needsRetry
                      ? () => model.retryMovie(item.movieId)
                      : null,
                  retrying: model.isRetrying(item.movieId),
                );
              },
            ),
          ),
        },
      ),
    );
  }
}
