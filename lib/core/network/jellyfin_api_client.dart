import 'package:dio/dio.dart';
import 'package:jellyfin_local_mirror/core/network/network_client.dart';
import 'package:jellyfin_local_mirror/core/utils/map_utils.dart';

class JellyfinApiClient {
  JellyfinApiClient({
    required NetworkClient networkClient,
    this.clientName = 'Jellyfin Local Mirror',
    this.deviceName = 'Flutter',
    this.appVersion = '0.1.0',
  }) : _networkClient = networkClient;

  final NetworkClient _networkClient;
  final String clientName;
  final String deviceName;
  final String appVersion;

  Future<Map<String, dynamic>> authenticateByName({
    required String serverUrl,
    required String username,
    required String password,
    required String deviceId,
  }) async {
    final dio = _createDio(serverUrl: serverUrl, deviceId: deviceId);
    final response = await dio.post<Map<String, dynamic>>(
      '/Users/AuthenticateByName',
      data: {
        'Username': username,
        'Pw': password,
      },
    );
    return asStringKeyedMap(response.data);
  }

  /// Fetch users from Jellyfin; older servers return a list, newer versions wrap
  /// results under an `Items` key, so both response shapes are supported.
  Future<List<Map<String, dynamic>>> getUsers({
    required String serverUrl,
    required String deviceId,
    String? token,
  }) async {
    final dio = _createDio(
      serverUrl: serverUrl,
      deviceId: deviceId,
      token: token,
      enableLogging: false,
    );
    final response = await dio.get<dynamic>('/Users');
    final data = response.data;
    if (data is Map) {
      return _mapList(data['Items']);
    }
    return _mapList(data);
  }

  Future<Response<ResponseBody>> downloadItem({
    required String serverUrl,
    required String deviceId,
    required String token,
    required String itemId,
  }) async {
    final dio = _createDio(
      serverUrl: serverUrl,
      deviceId: deviceId,
      token: token,
    );
    return dio.get<ResponseBody>(
      '/Items/$itemId/Download',
      queryParameters: {
        'api_key': token,
      },
      options: Options(
        responseType: ResponseType.stream,
        contentType: 'application/octet-stream',
        headers: {
          'Accept': '*/*',
        },
      ),
    );
  }

  Dio _createDio({
    required String serverUrl,
    required String deviceId,
    String? token,
    bool enableLogging = true,
  }) {
    final baseUrl = _normalizeBaseUrl(serverUrl);
    final dio = _networkClient.createWithBaseUrl(
      baseUrl,
      enableLogging: enableLogging,
    );
    dio.options.headers['X-Emby-Authorization'] = _buildAuthHeader(deviceId);
    if (token != null && token.isNotEmpty) {
      dio.options.headers['X-Emby-Token'] = token;
    }
    return dio;
  }

  String _buildAuthHeader(String deviceId) {
    return 'MediaBrowser Client="$clientName", '
        'Device="$deviceName", '
        'DeviceId="$deviceId", '
        'Version="$appVersion"';
  }

  String _normalizeBaseUrl(String serverUrl) {
    final trimmed = serverUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  List<Map<String, dynamic>> _mapList(Object? value) {
    if (value is List) {
      return value
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return [];
  }
}
