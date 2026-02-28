import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Сервис для проверки подключения к интернету
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamController<bool>? _connectionController;
  bool _hasConnection = true;

  /// Получить текущий статус подключения
  Future<bool> hasConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _hasConnection = result != ConnectivityResult.none;
      return _hasConnection;
    } catch (_) {
      return false;
    }
  }

  /// Поток изменений подключения
  Stream<bool> get onConnectionChanged {
    if (_connectionController == null) {
      _connectionController = StreamController<bool>.broadcast();
      _connectivity.onConnectivityChanged.listen(
        (result) {
          _hasConnection = result != ConnectivityResult.none;
          _connectionController?.add(_hasConnection);
        },
        onError: (_) {},
      );
    }
    return _connectionController!.stream;
  }

  /// Проверить, есть ли интернет (упрощённо: если есть сеть — считаем что есть интернет)
  Future<bool> hasInternetConnection() async {
    return await hasConnection();
  }

  void dispose() {
    _connectionController?.close();
    _connectionController = null;
  }
}

