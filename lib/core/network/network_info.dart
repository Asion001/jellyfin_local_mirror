import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:injectable/injectable.dart';

/// Abstract class for network connectivity information
abstract class NetworkInfo {
  Future<bool> get isConnected;
  Stream<bool> get onConnectivityChanged;
}

/// Implementation of NetworkInfo using connectivity_plus package
@LazySingleton(as: NetworkInfo)
class NetworkInfoImpl implements NetworkInfo {
  final Connectivity connectivity;

  NetworkInfoImpl(this.connectivity);

  @override
  Future<bool> get isConnected async {
    try {
      final result = await connectivity.checkConnectivity();
      return _isConnected(result);
    } catch (_) {
      // If NetworkManager/DBus is unavailable, assume connectivity and let
      // requests fail naturally if the network is actually down.
      return true;
    }
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return _connectivityStream();
  }

  Stream<bool> _connectivityStream() async* {
    try {
      await for (final result in connectivity.onConnectivityChanged) {
        yield _isConnected(result);
      }
    } catch (_) {
      // Surface a connected state to keep consumers alive if the stream fails.
      yield true;
    }
  }

  bool _isConnected(List<ConnectivityResult> results) {
    if (results.isEmpty) {
      return false;
    }
    return results.any((result) => result != ConnectivityResult.none);
  }
}
