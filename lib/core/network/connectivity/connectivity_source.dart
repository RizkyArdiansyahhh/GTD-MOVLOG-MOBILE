import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'connectivity_status.dart';

/// Contract for observing device network interface connectivity.
abstract class ConnectivitySource {
  /// Stream emitting status updates whenever network interfaces change.
  Stream<ConnectivityStatus> get onStatusChanged;

  /// Performs an immediate check of current device connectivity status.
  Future<ConnectivityStatus> checkStatus();
}

/// Production implementation of [ConnectivitySource] wrapping `connectivity_plus`.
class NetworkConnectivitySource implements ConnectivitySource {
  NetworkConnectivitySource({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<ConnectivityStatus> get onStatusChanged {
    return _connectivity.onConnectivityChanged.map(_mapResultsToStatus);
  }

  @override
  Future<ConnectivityStatus> checkStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _mapResultsToStatus(results);
    } catch (_) {
      return ConnectivityStatus.unknown;
    }
  }

  static ConnectivityStatus _mapResultsToStatus(
    List<ConnectivityResult> results,
  ) {
    if (results.isEmpty) {
      return ConnectivityStatus.offline;
    }
    final hasActiveConnection = results.any(
      (result) => result != ConnectivityResult.none,
    );
    return hasActiveConnection
        ? ConnectivityStatus.online
        : ConnectivityStatus.offline;
  }
}

/// In-memory / fake implementation of [ConnectivitySource] for deterministic testing.
class InMemoryConnectivitySource implements ConnectivitySource {
  InMemoryConnectivitySource({
    ConnectivityStatus initialStatus = ConnectivityStatus.online,
    this.shouldFailInitialCheck = false,
  }) : _currentStatus = initialStatus;

  ConnectivityStatus _currentStatus;
  bool shouldFailInitialCheck;
  final _controller = StreamController<ConnectivityStatus>.broadcast();

  ConnectivityStatus get currentStatus => _currentStatus;

  @override
  Stream<ConnectivityStatus> get onStatusChanged => _controller.stream;

  @override
  Future<ConnectivityStatus> checkStatus() async {
    if (shouldFailInitialCheck) {
      throw Exception('Failed to check connectivity');
    }
    return _currentStatus;
  }

  /// Emits a new connectivity status to listeners and updates current snapshot.
  void emit(ConnectivityStatus status) {
    _currentStatus = status;
    if (!_controller.isClosed) {
      _controller.add(status);
    }
  }

  void dispose() {
    _controller.close();
  }
}
