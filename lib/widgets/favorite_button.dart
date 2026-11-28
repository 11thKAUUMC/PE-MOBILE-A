import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import '../view_models/favorite_detail_view_model.dart';
import '../view_models/load_phase.dart';

class BookmarkGlyph extends StatelessWidget {
  const BookmarkGlyph({super.key, this.filled = false});

  final bool filled;

  @override
  Widget build(BuildContext context) => Icon(
    filled ? Icons.bookmark : Icons.bookmark_border,
    size: 34,
    color: Week09Style.accent,
  );
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key});

  Future<void> _toggle(
    BuildContext context,
    FavoriteDetailViewModel model,
  ) async {
    final message = await model.toggle();
    if (!context.mounted || message == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<FavoriteDetailViewModel>();
    final busy =
        model.isSaving ||
        model.phase == LoadPhase.loading ||
        model.phase == LoadPhase.idle;
    final failed = model.phase == LoadPhase.error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 63,
          height: 73,
          child: OutlinedButton(
            onPressed: busy
                ? null
                : failed
                ? model.load
                : () => _toggle(context, model),
            style: OutlinedButton.styleFrom(
              foregroundColor: Week09Style.accent,
              side: const BorderSide(color: Week09Style.border),
              padding: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: busy
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Week09Style.accent,
                      semanticsLabel: '즐겨찾기 처리 중',
                    ),
                  )
                : Tooltip(
                    message: failed
                        ? '즐겨찾기 조회 다시 시도'
                        : model.isFavorite
                        ? '즐겨찾기 해제'
                        : '즐겨찾기 추가',
                    child: failed
                        ? const Icon(Icons.refresh)
                        : BookmarkGlyph(filled: model.isFavorite),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '즐겨찾기',
          style: Week06Style.text(
            11,
            color: Week09Style.accent,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
