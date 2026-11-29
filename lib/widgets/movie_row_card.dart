import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/models/tmdb_movie_dto.dart';
import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import 'tmdb_poster_image.dart';

class MovieRowCard extends StatelessWidget {
  const MovieRowCard({
    super.key,
    required this.movieId,
    required this.movie,
    this.genres = const [],
    this.favorite = false,
    this.onOpen,
    this.onRetry,
    this.retrying = false,
  });

  final int movieId;
  final TmdbMovieDto? movie;
  final List<TmdbGenreDto> genres;
  final bool favorite;
  final VoidCallback? onOpen;
  final VoidCallback? onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final info = movie?.toMovie(genres);
    final description = [
      if (info != null && info.year > 0) '${info.year}',
      if (info != null && info.genre.isNotEmpty) info.genre,
    ].join(' · ');
    final caption = favorite
        ? '즐겨찾기한 영화'
        : info != null && info.averageRating > 0
        ? '평점 ${info.averageRating.toStringAsFixed(1)} / 5'
        : null;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Week09Style.border),
    );

    return Material(
      color: Week09Style.background,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen ?? () => context.push('/movies/$movieId', extra: info),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 144),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TmdbPosterImage(
                    posterPath: movie?.posterPath,
                    width: 78,
                    height: 116,
                    placeholder: const SizedBox(
                      width: 78,
                      height: 116,
                      child: ColoredBox(color: Week09Style.posterPlaceholder),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info?.title ?? '영화 #$movieId',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Week06Style.text(16, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description.isNotEmpty
                              ? description
                              : info == null
                              ? '영화 정보를 불러오지 못했습니다.'
                              : 'TMDB 영화',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Week06Style.text(12, color: Week06Style.muted),
                        ),
                        if (caption != null) ...[
                          const SizedBox(height: 9),
                          Text(
                            caption,
                            style: Week06Style.text(
                              13,
                              color: Week09Style.accent,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (onRetry != null)
                          TextButton(
                            onPressed: retrying ? null : onRetry,
                            style: TextButton.styleFrom(
                              foregroundColor: Week09Style.accent,
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                              textStyle: Week06Style.text(
                                12,
                                weight: FontWeight.w700,
                              ),
                            ),
                            child: Text(retrying ? '조회 중' : '정보 다시 불러오기'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
