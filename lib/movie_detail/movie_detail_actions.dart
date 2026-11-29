import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class MovieDetailActions extends StatelessWidget {
  const MovieDetailActions({
    super.key,
    required this.myRating,
    required this.onRatingPressed,
  });

  final double? myRating;
  final VoidCallback onRatingPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.warmWhite,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onRatingPressed,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(
                myRating == null
                    ? '평점 남기기'
                    : '내 평점 ${myRating!.toStringAsFixed(1)}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
