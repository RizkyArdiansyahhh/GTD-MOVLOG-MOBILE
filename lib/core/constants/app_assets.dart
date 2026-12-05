import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';

/// Centralized asset paths and pre-cached image providers for lightweight
/// raster icons across repeated list cards.
class AppAssets {
  const AppAssets._();

  static const String bargeIconPath = 'assets/icons/barge_icon.webp';
  static const String truckIconPath = 'assets/icons/truck_icon.webp';
  static const String notAvailableIconPath =
      'assets/icons/not_available_icon.webp';

  static const AssetImage bargeIcon = AssetImage(bargeIconPath);
  static const AssetImage truckIcon = AssetImage(truckIconPath);
  static const AssetImage notAvailableIcon = AssetImage(notAvailableIconPath);

  /// Warms Flutter's global [ImageCache] so list items render without flicker.
  static Future<void> precacheArmadaIcons(BuildContext context) async {
    await Future.wait([
      precacheImage(bargeIcon, context, onError: (_, _) {}).catchError((_) {}),
      precacheImage(truckIcon, context, onError: (_, _) {}).catchError((_) {}),
      precacheImage(
        notAvailableIcon,
        context,
        onError: (_, _) {},
      ).catchError((_) {}),
    ]);
  }
}

/// Renders a local asset icon with bounded decode resolution ([cacheWidth])
/// so Flutter decodes it once into [ImageCache] and reuses it across cards.
class AppAssetIcon extends StatelessWidget {
  const AppAssetIcon({
    super.key,
    required this.assetPath,
    this.size = 28,
    this.cacheWidth = 128,
    this.fallbackIcon,
    this.fallbackColor = AppColors.textPrimary,
  });

  final String assetPath;
  final double size;
  final int cacheWidth;
  final IconData? fallbackIcon;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      cacheWidth: cacheWidth,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) {
        if (fallbackIcon != null) {
          return GtdIcon(fallbackIcon!, size: size * 0.72, color: fallbackColor);
        }
        return SizedBox(width: size, height: size);
      },
    );
  }
}
