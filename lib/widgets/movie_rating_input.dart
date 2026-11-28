import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../theme/app_colors.dart';

class MovieRatingInput extends StatelessWidget {
  const MovieRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.color = AppColors.violet,
  });

  final double rating;
  final ValueChanged<double> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RatingBar(
      initialRating: rating,
      minRating: 1,
      itemCount: 5,
      itemSize: 36,
      ratingWidget: RatingWidget(
        full: Icon(Icons.star, color: color),
        half: Icon(Icons.star_half, color: color),
        empty: Icon(Icons.star_border, color: color),
      ),
      onRatingUpdate: onChanged,
    );
  }
}
