import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/mock_movies.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../models/movie.dart';
import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/favorite_detail_view_model.dart';
import '../view_models/load_phase.dart';
import '../view_models/my_ratings_view_model.dart';
import '../widgets/favorite_button.dart';
import '../widgets/movielog_button.dart';
import '../widgets/rating_dialog.dart';
import '../widgets/tmdb_poster_image.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key, required this.movieId, this.movie});

  final int? movieId;
  final Movie? movie;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  bool _overviewExpanded = false;

  Future<void> _rateMovie() async {
    final movie = widget.movie;
    if (movie == null || !movie.isTmdb) return;
    final auth = context.read<AuthViewModel>();
    final version = auth.sessionVersion;
    final vm = context.read<MyRatingsViewModel>();
    final favorite = context.read<FavoriteDetailViewModel>();
    final ratingMovie = TmdbMovieDto(
      id: movie.id,
      title: movie.title,
      posterPath: movie.posterPath,
    );
    final rating = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: .44),
      builder: (_) => RatingDialog(
        showAddToFavorite: !favorite.isFavorite,
        closeOnErrorCodes: const {
          'RATING409_1',
          'FAVORITE409_1',
          'MEMBER404_1',
        },
        onSubmit: (input, addToFavorites) =>
            favorite.saveRating(vm, ratingMovie, input, addToFavorites),
        onError: (message) {
          if (!mounted || !auth.isSignedIn(version)) return;
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
      ),
    );

    if (!mounted || rating == null || !auth.isSignedIn(version)) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('평점을 저장했습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie ?? findMovieById(widget.movieId);
    final ratings = context.watch<MyRatingsViewModel?>();
    final favorite = context.watch<FavoriteDetailViewModel?>();
    final myRating = ratings?.forMovie(movie?.id ?? 0)?.score;

    if (movie == null) {
      return const Scaffold(body: Center(child: Text('영화를 찾을 수 없습니다.')));
    }

    final metadata = [
      if (movie.year > 0) '${movie.year}',
      ...movie.tags.take(2),
    ].join(' · ');

    return Scaffold(
      backgroundColor: Week09Style.background,
      appBar: Week09Style.appBar(
        '영화 상세',
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/movies');
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Week09Style.pagePadding,
            20,
            Week09Style.pagePadding,
            32,
          ),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 220,
                child: movie.isTmdb
                    ? TmdbPosterImage(
                        posterPath: movie.backdropPath ?? movie.posterPath,
                        imageSize: 'w780',
                      )
                    : Image.asset(movie.posterAsset, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movie.title,
                          style: Week06Style.text(24, weight: FontWeight.w800),
                        ),
                        if (metadata.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            metadata,
                            style: Week06Style.text(
                              13,
                              color: Week06Style.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (movie.isTmdb && favorite != null) ...[
                  const SizedBox(width: 12),
                  const FavoriteButton(),
                ],
              ],
            ),
            const SizedBox(height: 20),
            if (movie.synopsis.isNotEmpty) _overview(movie.synopsis),
            if (myRating != null) ...[
              const SizedBox(height: 8),
              Text(
                '내 평점 ${myRating.toStringAsFixed(1)}',
                style: Week06Style.text(
                  13,
                  color: Week09Style.accent,
                  weight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 54),
            MovieLogButton(
              label: '평점 남기기',
              color: Week09Style.accent,
              onPressed:
                  movie.isTmdb &&
                      ratings != null &&
                      !ratings.isWriting &&
                      favorite != null &&
                      favorite.phase == LoadPhase.success &&
                      !favorite.isSaving
                  ? _rateMovie
                  : null,
            ),
            if (favorite?.writeError case final message?) ...[
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF1EF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  message,
                  style: Week06Style.text(13, color: const Color(0xFFB3261E)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _overview(String synopsis) {
    final style = Week06Style.text(14, color: Week06Style.muted, height: 1.85);
    return LayoutBuilder(
      builder: (context, constraints) {
        final text = TextPainter(
          text: TextSpan(text: synopsis, style: style),
          maxLines: 2,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final canExpand = text.didExceedMaxLines;
        text.dispose();

        if (!canExpand) return Text(synopsis, style: style);
        return Semantics(
          button: true,
          hint: _overviewExpanded ? '줄거리 접기' : '줄거리 펼치기',
          child: InkWell(
            onTap: () => setState(() => _overviewExpanded = !_overviewExpanded),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    synopsis,
                    style: style,
                    maxLines: _overviewExpanded ? null : 2,
                    overflow: _overviewExpanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  _overviewExpanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: Week09Style.accent,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
