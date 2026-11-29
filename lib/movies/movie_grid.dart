import 'package:flutter/material.dart';

import '../data/models/tmdb_movie_dto.dart';
import '../widgets/movie_card.dart';

class MovieGrid extends StatelessWidget {
  const MovieGrid({
    super.key,
    required this.movies,
    this.controller,
    this.footer,
    this.onMovieTap,
  });

  static const _crossAxisCount = 2;
  static const _horizontalPadding = 16.0;
  static const _crossAxisSpacing = 16.0;
  static const _cardTextHeight = 64.0;

  static const padding = EdgeInsets.fromLTRB(
    _horizontalPadding,
    0,
    _horizontalPadding,
    24,
  );

  static SliverGridDelegate gridDelegate(double maxWidth) {
    final itemWidth =
        (maxWidth -
            _horizontalPadding * 2 -
            _crossAxisSpacing * (_crossAxisCount - 1)) /
        _crossAxisCount;
    final itemHeight =
        itemWidth / MovieCard.posterAspectRatio + _cardTextHeight;

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: _crossAxisCount,
      crossAxisSpacing: _crossAxisSpacing,
      mainAxisSpacing: 16,
      childAspectRatio: itemWidth / itemHeight,
    );
  }

  final List<TmdbMovieDto> movies;
  final ScrollController? controller;
  final Widget? footer;
  final void Function(TmdbMovieDto movie)? onMovieTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: padding,
              sliver: SliverGrid(
                gridDelegate: gridDelegate(constraints.maxWidth),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final movie = movies[index];
                  return MovieCard(
                    movie: movie,
                    onTap: onMovieTap == null ? null : () => onMovieTap!(movie),
                  );
                }, childCount: movies.length),
              ),
            ),
            if (footer != null) SliverToBoxAdapter(child: footer),
          ],
        );
      },
    );
  }
}
