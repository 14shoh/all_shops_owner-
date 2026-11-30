import 'package:flutter/foundation.dart';

/// Отладочный вывод. В release-сборке ничего не печатает:
/// обычный print() продолжает писать в системный журнал и замедляет приложение,
/// а ещё оставляет там токены и данные запросов.
void logDebug(Object? message) {
  if (kDebugMode) {
    debugPrint(message?.toString());
  }
}