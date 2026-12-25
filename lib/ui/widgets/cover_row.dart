import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import 'cover.dart';

/// Cover, one or two lines of text and an optional control.
class CoverRow extends StatelessWidget {
  const CoverRow({
    super.key,
    required this.cover,
    required this.title,
    this.subtitle,
    this.strong = false,
    this.trailing,
    this.onTap,
  });

  final String? cover;
  final String title;
  final String? subtitle;
  final bool strong;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          Cover(cover, size: 48, radius: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: strong ? AppText.itemStrong : AppText.item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(subtitle!, style: AppText.meta, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}
