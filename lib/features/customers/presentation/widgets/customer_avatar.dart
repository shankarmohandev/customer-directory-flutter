import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/customer.dart';

/// Displays a circular customer portrait framed with a subtle ring and a
/// deterministic tinted-initials fallback when the image is unavailable.
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({
    super.key,
    required this.customer,
    this.radius = 23,
    this.showRingHalo = false,
  });

  final Customer customer;
  final double radius;
  final bool showRingHalo;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final diameter = radius * 2;
    final palette = _paletteFor(customer.id, isDark);

    Widget buildFallback() {
      return Container(
        width: diameter,
        height: diameter,
        color: palette.background,
        alignment: Alignment.center,
        child: Text(
          customer.initials,
          style: TextStyle(
            color: palette.foreground,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.72,
            letterSpacing: -0.2,
          ),
        ),
      );
    }

    final avatarCore = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: showRingHalo ? theme.colorScheme.surface : colors.border,
          width: showRingHalo ? 3.5 : (radius >= 32 ? 1.5 : 1.0),
        ),
      ),
      child: ClipOval(
        child: customer.hasImage
            ? Image.network(
                customer.image!,
                width: diameter,
                height: diameter,
                fit: BoxFit.cover,
                semanticLabel: '${customer.fullName} profile photo',
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded || frame != null) {
                    return child;
                  }
                  return buildFallback();
                },
                errorBuilder: (context, error, stackTrace) {
                  return buildFallback();
                },
              )
            : Semantics(
                label: '${customer.fullName} avatar initials',
                child: buildFallback(),
              ),
      ),
    );

    if (!showRingHalo) return avatarCore;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: avatarCore,
    );
  }

  _AvatarPalette _paletteFor(int id, bool isDark) {
    final index = id.abs() % _lightPalettes.length;
    return isDark ? _darkPalettes[index] : _lightPalettes[index];
  }
}

class _AvatarPalette {
  const _AvatarPalette(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

const List<_AvatarPalette> _lightPalettes = [
  _AvatarPalette(Color(0xFFEEF2FF), Color(0xFF4338CA)), // Indigo
  _AvatarPalette(Color(0xFFE0F2FE), Color(0xFF0369A1)), // Sky
  _AvatarPalette(Color(0xFFECFDF5), Color(0xFF047857)), // Emerald
  _AvatarPalette(Color(0xFFF5F3FF), Color(0xFF6D28D9)), // Violet
  _AvatarPalette(Color(0xFFFFF7ED), Color(0xFFC2410C)), // Orange
  _AvatarPalette(Color(0xFFFDF2F8), Color(0xFFBE185D)), // Pink
  _AvatarPalette(Color(0xFFF0FDFA), Color(0xFF0F766E)), // Teal
];

const List<_AvatarPalette> _darkPalettes = [
  _AvatarPalette(Color(0xFF1F2147), Color(0xFFA5B4FC)), // Indigo
  _AvatarPalette(Color(0xFF0D2538), Color(0xFF7DD3FC)), // Sky
  _AvatarPalette(Color(0xFF0A2A22), Color(0xFF6EE7B7)), // Emerald
  _AvatarPalette(Color(0xFF231840), Color(0xFFC4B5FD)), // Violet
  _AvatarPalette(Color(0xFF331B0B), Color(0xFFFDBA74)), // Orange
  _AvatarPalette(Color(0xFF331124), Color(0xFFF9A8D4)), // Pink
  _AvatarPalette(Color(0xFF0C2A29), Color(0xFF5EEAD4)), // Teal
];
