import 'package:flutter/material.dart';

import '../view_models/paged_movies_view_model.dart';
import 'movie_page_footer.dart';
import 'movie_row_card.dart';

class PagedMovieList extends StatelessWidget {
  const PagedMovieList({
    super.key,
    required this.model,
    this.controller,
    this.automatic = false,
  });

  final PagedMoviesViewModel model;
  final ScrollController? controller;
  final bool automatic;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: controller,
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      SliverList.separated(
        itemCount: model.movies.length,
        separatorBuilder: (_, _) => const SizedBox(height: 20),
        itemBuilder: (context, index) {
          final movie = model.movies[index];
          return MovieRowCard(
            key: ValueKey(movie.id),
            movieId: movie.id,
            movie: movie,
            genres: model.genres,
          );
        },
      ),
      SliverFillRemaining(
        hasScrollBody: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(top: 24, bottom: model.search ? 150 : 86),
            child: MoviePageFooter(
              hasMore: model.hasMore,
              loading: model.isLoadingMore,
              error: model.loadMoreError,
              onLoadMore: model.loadNextPage,
              automatic: automatic,
              search: model.search,
            ),
          ),
        ),
      ),
    ],
  );
}
