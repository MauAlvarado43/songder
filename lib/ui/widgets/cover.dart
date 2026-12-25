import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Album art, never cropped and with nothing on top, as Spotify's design rules ask.
class Cover extends StatelessWidget {
  const Cover(this.url, {super.key, this.size, this.radius = 8});

  final String? url;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final pixels = size == null ? null : (size! * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        color: AppColors.field,
        child: url == null
            ? null
            : Image.network(url!, fit: BoxFit.contain, cacheWidth: pixels, errorBuilder: (_, _, _) => const SizedBox()),
      ),
    );
  }
}
