import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

class OverlayService extends ChangeNotifier {
  static const String _overlayStateKey = 'overlay_active';
  bool _isOverlayActive = false;

  bool get isOverlayActive => _isOverlayActive;

  OverlayService(BuildContext context) {
    _loadState(context);
  }

  /// Load the overlay state from SharedPreferences
  Future<void> _loadState(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isOverlayActive = prefs.getBool(_overlayStateKey) ?? false;
      notifyListeners();

      // If overlay was active, restart it
      if (_isOverlayActive) {
        await _restartOverlay(context);
      }
    } catch (e) {
      debugPrint('Error loading overlay state: $e');
    }
  }

  /// Save the overlay state to SharedPreferences
  Future<void> _saveState(bool state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_overlayStateKey, state);
    } catch (e) {
      debugPrint('Error saving overlay state: $e');
    }
  }

  /// Start the overlay
  Future<bool> startOverlay(BuildContext context) async {
    try {
      // Check if permission is granted
      final status = await FlutterOverlayWindow.isPermissionGranted();

      if (status != true) {
        // Request permission
        final granted = await FlutterOverlayWindow.requestPermission();
        if (!(granted ?? true)) {
          debugPrint('Overlay permission denied');
          return false;
        }
      }

      // Show the overlay
      await FlutterOverlayWindow.showOverlay(
        enableDrag:
            true, // Disable drag since we're handling movement ourselves
        overlayTitle: "Overlay Active",
        overlayContent: 'Overlay is Enabled',
        flag: OverlayFlag.defaultFlag,
        visibility: NotificationVisibility.visibilityPublic,
        positionGravity: PositionGravity.auto, // Center the overlay window
        height: WindowSize.matchParent, // Match screen dimensions
        width: WindowSize.matchParent, // Match screen dimensions
      );

      _isOverlayActive = true;
      await _saveState(true);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error starting overlay: $e');
      return false;
    }
  }

  /// Stop the overlay
  Future<void> stopOverlay() async {
    try {
      final isActive = await FlutterOverlayWindow.isActive();
      if (isActive == true) {
        await FlutterOverlayWindow.closeOverlay();
      }

      _isOverlayActive = false;
      await _saveState(false);
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping overlay: $e');
    }
  }

  /// Restart overlay (used when app restarts and overlay was previously active)
  Future<void> _restartOverlay(BuildContext context) async {
    try {
      final isActive = await FlutterOverlayWindow.isActive();
      if (isActive != true) {
        await startOverlay(context);
      }
    } catch (e) {
      debugPrint('Error restarting overlay: $e');
    }
  }

  /// Toggle overlay on/off
  Future<void> toggleOverlay(BuildContext context) async {
    if (_isOverlayActive) {
      await stopOverlay();
    } else {
      await startOverlay(context);
    }
  }
}
