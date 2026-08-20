import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../router.dart'; // To access rootNavigatorKey
import '../l10n/app_localizations.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();

  factory ConnectivityService() {
    return _instance;
  }

  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _wasOffline = false;
  OverlayEntry? _overlayEntry;
  Timer? _dismissTimer;

  void initialize() {
    // connectivity_plus 6.x+ returns a List<ConnectivityResult> 
    _subscription = _connectivity.onConnectivityChanged.listen((List<ConnectivityResult> results) {
      debugPrint('DEBUG: Connectivity status changed: $results');
      final isOffline = results.every((r) => r == ConnectivityResult.none);
      
      if (isOffline) {
        _wasOffline = true;
        _showOfflineBanner();
      } else {
        if (_wasOffline) {
          _wasOffline = false;
          _showOnlineBanner();
        }
      }
    });
  }

  void dispose() {
    _subscription?.cancel();
    _dismissTimer?.cancel();
    _hideBanner();
  }

  void _showOfflineBanner() {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    _hideBanner();

    _overlayEntry = OverlayEntry(
      builder: (context) {
        final l = AppLocalizations.of(context);

        return Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 24,
          right: 24,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, -20 * (1.0 - value)),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.red.shade600,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(50),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l.get('internetDisconnected'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    try {
      Overlay.of(context).insert(_overlayEntry!);
    } catch (e) {
      debugPrint('Error inserting offline overlay: $e');
    }
  }

  void _showOnlineBanner() {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    _hideBanner();

    _overlayEntry = OverlayEntry(
      builder: (context) {
        final l = AppLocalizations.of(context);
        
        return Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 24,
          right: 24,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, -20 * (1.0 - value)),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.green.shade600,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(50),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l.get('connectionRestored'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    try {
      Overlay.of(context).insert(_overlayEntry!);
    } catch (e) {
      debugPrint('Error inserting online overlay: $e');
    }

    _dismissTimer?.cancel();
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      _hideBanner();
    });
  }

  void _hideBanner() {
    _dismissTimer?.cancel();
    if (_overlayEntry != null) {
      try {
        _overlayEntry!.remove();
      } catch (e) {
        debugPrint('Error removing overlay: $e');
      }
      _overlayEntry = null;
    }
  }
}
