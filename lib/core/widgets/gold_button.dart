import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Main call to action: engraved gold plate that sinks when pressed.
class GoldButton extends StatefulWidget {
  const GoldButton({super.key, required this.label, required this.onPressed});

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> {
  bool _down = false;

  bool get _enabled => widget.onPressed != null;

  void _setDown(bool value) {
    if (_enabled && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: _enabled,
      child: GestureDetector(
        onTapDown: (_) => _setDown(true),
        onTapCancel: () => _setDown(false),
        onTapUp: (_) => _setDown(false),
        onTap: _enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: _enabled ? 1 : 0.4,
            duration: const Duration(milliseconds: 200),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: _down
                      ? const [AppColors.gold, AppColors.goldDark]
                      : const [AppColors.goldGlow, AppColors.gold],
                ),
                border: Border.all(color: const Color(0xFFF7DDA0), width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(
                      alpha: _down ? 0.15 : 0.35,
                    ),
                    blurRadius: _down ? 8 : 24,
                    offset: Offset(0, _down ? 2 : 8),
                  ),
                ],
              ),
              child: Text(
                widget.label.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppText.button.copyWith(color: AppColors.night),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
