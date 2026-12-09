
import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import 'storage_service.dart';

class ApiService {
  final StorageService storage;
  final void Function()? onUnauthorized;

  late final Dio dio;

  ApiService({
    required this.storage,
    this.onUnauthorized,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _configureInterceptors();
  }

  void _configureInterceptors() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublicRoute =
              options.path == ApiConstants.login ||
              options.path == ApiConstants.register;

          if (!isPublicRoute) {
            final token = await storage.getToken();

            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          final isPublicRoute =
              error.requestOptions.path == ApiConstants.login ||
              error.requestOptions.path == ApiConstants.register;

          if (error.response?.statusCode == 401 &&
              !isPublicRoute) {
            await storage.deleteToken();
            onUnauthorized?.call();
          }

          handler.next(error);
        },
      ),
    );
  }

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return await dio.get(
      path,
      queryParameters: queryParameters,
    );
  }

  Future<Response> post(
    String path, {
    dynamic data,
  }) async {
    return await dio.post(path, data: data);
  }

  Future<Response> delete(String path) async {
    return await dio.delete(path);
  }
}
