import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/movie_record.dart';

class MovieRecordApiService {
  MovieRecordApiService(this._dio);

  final Dio _dio;

  Future<MovieRecordResult> create(CreateMovieRecordRequest request) async {
    final response = await _dio.post(
      '/v8/movie-records',
      data: request.toJson(),
    );
    final body = CommonResponse<MovieRecordResult>.fromJson(
      response.data as Map<String, dynamic>,
      MovieRecordResult.fromJson,
    );
    final result = body.result;
    if (result == null) {
      throw StateError('영화 기록 result가 없습니다.');
    }
    return result;
  }
}
