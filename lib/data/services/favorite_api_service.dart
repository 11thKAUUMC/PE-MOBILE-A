import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/favorite_check_dto.dart';
import '../models/favorite_response_dto.dart';

class FavoriteApiService {
  FavoriteApiService(this._dio);

  final Dio _dio;
  static const _path = '/v8/favorites';

  Future<FavoriteResponseDto> addFavorite(int movieId) => movieLogRequest(
    () async {
      final response = await _dio.post(_path, data: {'movieId': movieId});
      return readMovieLogResult(response, 201, FavoriteResponseDto.fromJson) ??
          (throw const MovieLogException('즐겨찾기 응답을 확인할 수 없어요.'));
    },
  );

  Future<List<FavoriteResponseDto>> fetchMyFavorites() =>
      movieLogRequest(() async {
        final response = await _dio.get(_path);
        return readMovieLogResult(
              response,
              200,
              (value) =>
                  (value as List).map(FavoriteResponseDto.fromJson).toList(),
            ) ??
            (throw const MovieLogException('즐겨찾기 목록을 확인할 수 없어요.'));
      });

  Future<FavoriteCheckDto> checkFavorite(int movieId) =>
      movieLogRequest(() async {
        final response = await _dio.get('$_path/$movieId');
        return readMovieLogResult(
              response,
              200,
              (value) => FavoriteCheckDto.fromJson(value, movieId: movieId),
            ) ??
            (throw const MovieLogException('즐겨찾기 여부를 확인할 수 없어요.'));
      });

  Future<void> deleteFavorite(int movieId) => movieLogRequest(() async {
    await _dio.delete('$_path/$movieId');
  });
}
