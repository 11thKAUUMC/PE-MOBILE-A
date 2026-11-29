import 'favorite_response_dto.dart';
import 'tmdb_movie_dto.dart';

class FavoriteListItem {
  const FavoriteListItem({required this.favorite, this.movie});

  final FavoriteResponseDto favorite;
  final TmdbMovieDto? movie;

  int get movieId => favorite.movieId;
  bool get needsRetry => movie?.posterPath?.isNotEmpty != true;
}
