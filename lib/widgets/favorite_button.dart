import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../view_models/favorite_detail_view_model.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key});

  Future<void> _toggle(
    BuildContext context,
    FavoriteDetailViewModel viewModel,
  ) async {
    await viewModel.toggle();
    if (!context.mounted || viewModel.errorMessage != null) return;
    final message = viewModel.isFavorite
        ? '즐겨찾기에 추가했습니다.'
        : '즐겨찾기에서 삭제했습니다.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FavoriteDetailViewModel>(
      builder: (context, viewModel, _) {
        final busy = viewModel.isLoading || viewModel.isSaving;
        final canToggle = !busy && viewModel.hasLoadedStatus;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: canToggle ? () => _toggle(context, viewModel) : null,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: busy
                      ? const Center(
                          child: SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.violet,
                            ),
                          ),
                        )
                      : Icon(
                          viewModel.isFavorite
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: AppColors.violet,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: canToggle ? () => _toggle(context, viewModel) : null,
              child: const Text(
                '즐겨찾기',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.violet,
                ),
              ),
            ),
            if (!viewModel.hasLoadedStatus && !viewModel.isLoading)
              IconButton(
                tooltip: '여부 다시 확인',
                color: AppColors.violet,
                visualDensity: VisualDensity.compact,
                onPressed: viewModel.load,
                icon: const Icon(Icons.refresh, size: 18),
              ),
          ],
        );
      },
    );
  }
}
