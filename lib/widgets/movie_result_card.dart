import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tmdb_poster_image.dart';

class MovieResultCard extends StatelessWidget {
  const MovieResultCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.posterPath,
    this.isFavorite = false,
    this.showPlaceholder = false,
    this.onTap,
    this.note,
  });

  final String title;
  final String subtitle;
  final String? posterPath;
  final bool isFavorite;
  final bool showPlaceholder;
  final VoidCallback? onTap;
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: showPlaceholder
                ? Container(
                    width: 72,
                    height: 104,
                    color: AppColors.lavender,
                  )
                : TmdbPosterImage(
                    posterPath: posterPath,
                    width: 72,
                    height: 104,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.bodySmall),
                if (isFavorite) ...[
                  const SizedBox(height: 4),
                  Text(
                    '즐겨찾기한 영화',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.violet,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (note != null) ...[const SizedBox(height: 4), note!],
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
