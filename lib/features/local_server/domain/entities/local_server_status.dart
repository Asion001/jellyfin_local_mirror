import 'package:equatable/equatable.dart';

enum LocalServerState { stopped, starting, running, stopping, error }

class LocalServerStatus extends Equatable {
  final LocalServerState state;
  final int? port;
  final String? baseUrl;
  final String? message;

  const LocalServerStatus({
    required this.state,
    this.port,
    this.baseUrl,
    this.message,
  });

  bool get isRunning => state == LocalServerState.running;

  LocalServerStatus copyWith({
    LocalServerState? state,
    int? port,
    String? baseUrl,
    String? message,
  }) {
    return LocalServerStatus(
      state: state ?? this.state,
      port: port ?? this.port,
      baseUrl: baseUrl ?? this.baseUrl,
      message: message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [state, port, baseUrl, message];
}
