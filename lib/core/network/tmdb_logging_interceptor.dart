import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class TmdbLoggingInterceptor extends Interceptor {
  String _requestLabel(RequestOptions options) {
    final page = options.queryParameters['page'];
    return '${options.method} ${options.uri.path}${page is int ? ' page=$page' : ''}';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[TMDB 요청] ${_requestLabel(options)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
      '[TMDB 응답] ${response.statusCode} ${_requestLabel(response.requestOptions)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[TMDB 오류] ${_requestLabel(err.requestOptions)} status=${err.response?.statusCode} type=${err.type.name}',
    );
    handler.next(err);
  }
}
