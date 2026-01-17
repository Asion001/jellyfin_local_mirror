import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/core/network/network_info.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

/// Network client factory for creating configured Dio instances
@lazySingleton
class NetworkClient {
  final NetworkInfo networkInfo;
  Dio? _dio;

  NetworkClient(this.networkInfo);

  Dio get dio {
    if (_dio == null) {
      _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 120),
          sendTimeout: const Duration(seconds: 120),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      _dio!.interceptors.addAll([
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
        ),
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final hasConnection = await networkInfo.isConnected;
            if (!hasConnection) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  error: 'No internet connection',
                  type: DioExceptionType.connectionError,
                ),
              );
            }
            return handler.next(options);
          },
        ),
      ]);
    }
    return _dio!;
  }

  /// Create a new Dio instance with custom base URL
  Dio createWithBaseUrl(String baseUrl, {bool enableLogging = true}) {
    final newDio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 120),
        sendTimeout: const Duration(seconds: 120),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    final interceptors = <Interceptor>[
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final hasConnection = await networkInfo.isConnected;
          if (!hasConnection) {
            return handler.reject(
              DioException(
                requestOptions: options,
                error: 'No internet connection',
                type: DioExceptionType.connectionError,
              ),
            );
          }
          return handler.next(options);
        },
      ),
    ];

    if (enableLogging) {
      interceptors.insert(
        0,
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
        ),
      );
    }

    newDio.interceptors.addAll(interceptors);

    return newDio;
  }

  /// Add authentication token to all requests
  void setAuthToken(String token) {
    dio.options.headers['X-Emby-Token'] = token;
  }

  /// Remove authentication token
  void clearAuthToken() {
    dio.options.headers.remove('X-Emby-Token');
  }

  /// Set device information for Jellyfin
  void setDeviceInfo({
    required String deviceId,
    required String deviceName,
    required String appVersion,
  }) {
    dio.options.headers['X-Emby-Authorization'] =
        'MediaBrowser Client="Jellyfin Local Mirror", '
        'Device="$deviceName", '
        'DeviceId="$deviceId", '
        'Version="$appVersion"';
  }
}
