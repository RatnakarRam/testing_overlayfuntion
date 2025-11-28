import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

@pragma("vm:entry-point")
void overlayMain() {
  runApp(const OverlayWidget());
}

class OverlayWidget extends StatefulWidget {
  const OverlayWidget({super.key});

  @override
  State<OverlayWidget> createState() => _OverlayWidgetState();
}

class _OverlayWidgetState extends State<OverlayWidget>
    with SingleTickerProviderStateMixin {
  bool _isOnRight = false;
  late AnimationController _animationController;
  late Animation<double> _positionAnimation;
  // Default position to the left
  // Track if options menu is showing

  // Variable to track if the tap happened during animation
  bool _isDuringAnimation = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _positionAnimation =
        Tween<double>(
          begin: -0.8, // Start on the left side
          end: 0.8, // End on the right side
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    // Initially, the icon should be on the left (-0.8), so isOnRight is false
    _isOnRight = false;

    // Listen to animation status to revert icon when animation completes
    _animationController.addStatusListener(_onAnimationStatusChanged);
  }

  @override
  void dispose() {
    _animationController.removeStatusListener(_onAnimationStatusChanged);
    _animationController.dispose();
    super.dispose();
  }

  void _onAnimationStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      // Animation finished, revert to normal icon and update position
      setState(() {
        _isDuringAnimation = false;
        _isOnRight = status == AnimationStatus.completed;
      });
    }
  }

  void _togglePosition() {
    setState(() {
      _isOnRight = !_isOnRight;
    });

    if (_isOnRight) {
      _animationController.forward(); // Move to right
    } else {
      _animationController.reverse(); // Move to left
    }
  }

  void _onIconTap() {
    // When user taps the icon during animation, show a different icon temporarily

    setState(() {
      _isDuringAnimation = true;
    });

    _togglePosition();
  }

  void _showOptionsDialog() {
    setState(() {});

    // In overlay context, we'll use a custom overlay for the menu
    _showOptionsMenu();
  }

  void _showOptionsMenu() {
    // For overlay windows, showing a standard dialog can be problematic
    // We'll use a custom overlay approach if possible
    // For now, let's implement a simple solution by showing options directly
    // This is a simplified approach that could be enhanced later
    _showSimpleOptions();
  }

  void _showSimpleOptions() {
    // Create a custom overlay for the options menu
    // Since showing dialogs from overlay can be complex,
    // we'll create our own custom options
    if (_overlayContext == null) return;

    showMenu(
      context: _overlayContext!,
      position: RelativeRect.fromLTRB(100, 180, 0, 0), // Position near the icon
      items: [
        PopupMenuItem(
          value: 'turn_off',
          child: Row(
            children: [
              Icon(Icons.power_settings_new, color: Colors.red),
              SizedBox(width: 8),
              Text('Turn Off Overlay'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'change_icon',
          child: Row(
            children: [
              Icon(Icons.edit, color: Colors.blue),
              SizedBox(width: 8),
              Text('Change Icon'),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == 'turn_off') {
        FlutterOverlayWindow.closeOverlay();
      } else if (value == 'change_icon') {
        _showIconSelection();
      }
      setState(() {});
    });
  }

  void _showIconSelection() {
    List<Map<String, dynamic>> icons = [
      {'icon': Icons.layers_rounded, 'name': 'Layers'},
      {'icon': Icons.apps, 'name': 'Apps'},
      {'icon': Icons.circle, 'name': 'Circle'},
      {'icon': Icons.star, 'name': 'Star'},
      {'icon': Icons.favorite, 'name': 'Heart'},
      {'icon': Icons.flash_on, 'name': 'Flash'},
    ];

    // For simplicity, we'll just show another menu for icon selection
    List<PopupMenuEntry> iconMenuItems = icons.map((item) {
      return PopupMenuItem(
        value: item['icon'],
        child: Row(
          children: [
            Icon(item['icon'], color: Colors.white),
            SizedBox(width: 8),
            Text(item['name'], style: TextStyle(color: Colors.white)),
          ],
        ),
      );
    }).toList();

    if (_overlayContext == null) return;

    showMenu(
      context: _overlayContext!,
      position: RelativeRect.fromLTRB(
        100,
        220,
        0,
        0,
      ), // Position below the first menu
      items: iconMenuItems,
    ).then((selectedIcon) {
      // In a real app, you would save the selected icon to preferences
      // For now, we're just closing the selection
    });
  }

  BuildContext? _overlayContext;

  Future<void> _handleLongPress() async {
    // Show the options menu instead of closing the overlay
    _showOptionsDialog();
  }

  @override
  Widget build(BuildContext context) {
    _overlayContext = context;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Background container that's completely transparent and non-interactive
            Positioned.fill(
              child: Container(
                color: Colors.transparent,
                child: const SizedBox.shrink(), // Minimal widget
              ),
            ),
            AnimatedBuilder(
              animation: _positionAnimation,
              builder: (context, child) {
                // Since LayoutBuilder might not work well with overlays,
                // we'll use MediaQuery to get screen dimensions
                double screenWidth = MediaQuery.of(context).size.width;
                double calculatedLeft;

                // Handle case where screenWidth is 0 (initial state) or very small
                if (screenWidth <= 100) { // Increased minimum width check 
                  // Default to left side with some padding when constraints not yet available
                  calculatedLeft = 50.0; // Use a safe default position
                } else {
                  // Safely access the animation value
                  double animationValue = _positionAnimation.value;
                  calculatedLeft = screenWidth * (1 + animationValue) / 2;
                  // Ensure the calculated position stays within bounds
                  // Widget is 60px wide, so we need at least 30px margins on each side
                  calculatedLeft = calculatedLeft.clamp(
                    30.0, // Minimum left margin (half of widget width)
                    screenWidth - 90.0, // Maximum right position (screenWidth - widgetWidth - margin)
                  );
                }

                return Positioned(
                  top: 200.0, // Centered top position for better visibility
                  left: calculatedLeft,
                  child: GestureDetector(
                    onTap: _onIconTap,
                    onLongPress: _handleLongPress,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.deepPurple.shade600,
                            Colors.purpleAccent.shade400,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 15,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: Colors.purpleAccent.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          // Show different icon when tap happens during animation
                          _isDuringAnimation
                              ? Icons
                                    .flash_on // More distinctive icon
                              : Icons.layers_rounded,
                          color: _isDuringAnimation
                              ? Colors.yellow
                              : Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
