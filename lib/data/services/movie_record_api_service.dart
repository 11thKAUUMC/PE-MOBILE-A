import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/movie_record.dart';

class MovieRecordApiService {
  MovieRecordApiService(this._dio);

  final Dio _dio;

  Future<MovieRecordResponse> create(MovieRecordRequest request) =>
      movieLogRequest(() async {
        final response = await _dio.post(
          '/v8/movie-records',
          data: request.toJson(),
        );
        return readMovieLogResult(
              response,
              201,
              MovieRecordResponse.fromJson,
            ) ??
            (throw const MovieLogException('영화 기록 응답을 확인할 수 없어요.'));
      });
}
