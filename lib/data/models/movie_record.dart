import 'favorite_response_dto.dart';
import 'rating_dto.dart';
import 'rating_request.dart';

class MovieRecordRequest {
  const MovieRecordRequest({
    required this.rating,
    required this.addToFavorites,
  });

  final CreateRatingRequest rating;
  final bool addToFavorites;

  Map<String, dynamic> toJson() => {
    ...rating.toJson(),
    'addToFavorites': addToFavorites,
  };
}

class MovieRecordResponse {
  const MovieRecordResponse({required this.rating, required this.favorite});

  factory MovieRecordResponse.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    return MovieRecordResponse(
      rating: RatingDto.fromJson(json['rating'] as Map<String, dynamic>),
      favorite: json['favorite'] == null
          ? null
          : FavoriteResponseDto.fromJson(json['favorite']),
    );
  }

  final RatingDto rating;
  final FavoriteResponseDto? favorite;
}
