import 'package:dio/dio.dart';
import 'package:jellyfin_local_mirror/core/network/network_client.dart';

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
    final response = await dio.post(
      '/Users/AuthenticateByName',
      data: {
        'Username': username,
        'Pw': password,
      },
    );
    return _asMap(response.data);
  }

  Future<List<Map<String, dynamic>>> getUsers({
    required String serverUrl,
    required String deviceId,
    String? token,
  }) async {
    final dio = _createDio(
      serverUrl: serverUrl,
      deviceId: deviceId,
      token: token,
    );
    final response = await dio.get('/Users');
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (data is Map && data['Items'] is List) {
      return (data['Items'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return [];
  }

  Dio _createDio({
    required String serverUrl,
    required String deviceId,
    String? token,
  }) {
    final baseUrl = _normalizeBaseUrl(serverUrl);
    final dio = _networkClient.createWithBaseUrl(baseUrl);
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

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }
}
