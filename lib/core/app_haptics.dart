import 'dart:async';

import 'package:flutter/services.dart';

/// Lightweight native haptics with a small cooldown so taps feel clean.
abstract final class AppHaptics {
  static DateTime? _lastPulseAt;

  static bool _ready(Duration cooldown) {
    final now = DateTime.now();
    if (_lastPulseAt != null && now.difference(_lastPulseAt!) < cooldown) {
      return false;
    }
    _lastPulseAt = now;
    return true;
  }

  static void _run(Future<void> Function() action, {Duration cooldown = const Duration(milliseconds: 45)}) {
    if (!_ready(cooldown)) return;
    unawaited(
      Future<void>(() async {
        try {
          await action();
        } catch (_) {
          // Ignore unsupported haptics on some devices.
        }
      }),
    );
  }

  /// List taps, chips, bottom nav changes, toggles.
  static void selection() {
    _run(HapticFeedback.selectionClick);
  }

  /// Notable confirmations: OTP sent, copy-to-clipboard.
  static void gentle() {
    _run(HapticFeedback.lightImpact, cooldown: const Duration(milliseconds: 70));
  }

  /// Completed flows: login, role chosen, donation submitted, profile saved.
  static void success() {
    _run(HapticFeedback.mediumImpact, cooldown: const Duration(milliseconds: 90));
  }

  /// Failed verify, validation errors.
  static void error() {
    _run(HapticFeedback.heavyImpact, cooldown: const Duration(milliseconds: 120));
  }
}
