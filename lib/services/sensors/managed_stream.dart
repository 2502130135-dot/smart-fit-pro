import 'dart:async';

import 'package:flutter/foundation.dart';

/// Envoltura de un listener de sensor con ciclo de vida explícito.
///
/// - `start()` se suscribe (si no lo estaba ya).
/// - `stop()`  cancela la suscripción → el SO apaga el sensor (RNF-01 batería).
/// - Si el sensor no existe o falla, marca `available = false` y NO truena la app
///   (RNF-04 manejo defensivo / fallback).
class ManagedStream<T> {
  ManagedStream(this.name, this._factory);

  final String name;
  final Stream<T> Function() _factory;

  StreamSubscription<T>? _sub;
  bool available = true;
  Object? lastError;

  bool get isActive => _sub != null;

  void start(void Function(T event) onData, {void Function(Object error)? onError}) {
    if (_sub != null || !available) return;
    try {
      _sub = _factory().listen(
        onData,
        onError: (Object e) {
          available = false;
          lastError = e;
          _sub = null;
          debugPrint('[Sensor] $name no disponible: $e');
          onError?.call(e);
        },
        cancelOnError: true,
      );
      debugPrint('[Batería] Listener $name ACTIVADO');
    } catch (e) {
      // Algunas plataformas lanzan de forma síncrona si el sensor no existe.
      available = false;
      lastError = e;
      _sub = null;
      debugPrint('[Sensor] $name no disponible: $e');
      onError?.call(e);
    }
  }

  Future<void> stop() async {
    final s = _sub;
    if (s == null) return;
    _sub = null;
    await s.cancel();
    debugPrint('[Batería] Listener $name LIBERADO');
  }

  /// Permite reintentar un sensor tras conceder un permiso.
  void resetAvailability() {
    available = true;
    lastError = null;
  }
}
