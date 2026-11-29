import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/load_phase.dart';
import '../view_models/paged_movies_view_model.dart';
import 'movielog_button.dart';

class MoviePageFooter extends StatelessWidget {
  const MoviePageFooter({
    super.key,
    required this.viewModel,
    this.showLoadMoreButton = true,
    this.loadMoreLabel = '더 보기',
    this.padding = const EdgeInsets.all(16),
    this.buttonRadius = 12,
    this.endMessage = '모든 영화를 확인했습니다.',
  });

  final PagedMoviesViewModel viewModel;
  final bool showLoadMoreButton;
  final String loadMoreLabel;
  final EdgeInsetsGeometry padding;
  final double buttonRadius;
  final String endMessage;

  @override
  Widget build(BuildContext context) {
    if (viewModel.isLoadingMore) {
      return Padding(
        padding: padding,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.gray,
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          child: const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.white,
            ),
          ),
        ),
      );
    }

    if (viewModel.loadMoreError != null) {
      return Padding(
        padding: padding,
        child: Column(
          children: [
            Text(
              viewModel.loadMoreError!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            MovieLogButton(
              width: double.infinity,
              borderRadius: buttonRadius,
              label: '다음 페이지 다시 시도',
              onPressed: viewModel.phase == LoadPhase.ready
                  ? viewModel.loadNextPage
                  : null,
            ),
          ],
        ),
      );
    }

    if (!viewModel.hasMore) {
      if (endMessage.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: padding,
        child: Text(
          endMessage,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall,
        ),
      );
    }

    if (!showLoadMoreButton) return const SizedBox.shrink();

    return Padding(
      padding: padding,
      child: MovieLogButton(
        width: double.infinity,
        borderRadius: buttonRadius,
        label: loadMoreLabel,
        onPressed: viewModel.phase == LoadPhase.ready
            ? viewModel.loadNextPage
            : null,
      ),
    );
  }
}
