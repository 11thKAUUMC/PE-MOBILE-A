import 'package:flutter/material.dart';

import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import 'movielog_button.dart';

class MoviePageFooter extends StatelessWidget {
  const MoviePageFooter({
    super.key,
    required this.hasMore,
    required this.loading,
    required this.error,
    required this.onLoadMore,
    this.automatic = false,
    this.search = false,
  });

  final bool hasMore;
  final bool loading;
  final bool error;
  final VoidCallback onLoadMore;
  final bool automatic;
  final bool search;

  @override
  Widget build(BuildContext context) {
    final caption = Week06Style.text(13, color: Week06Style.muted);
    if (!hasMore) return Text('모든 영화를 확인했습니다.', style: caption);
    if (automatic && !error) {
      return loading
          ? const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(
                color: Week09Style.accent,
                strokeWidth: 2,
                semanticsLabel: '다음 페이지 불러오는 중',
              ),
            )
          : const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error) ...[
          Text(
            '추가 영화 조회에 실패했습니다.',
            textAlign: TextAlign.center,
            style: caption,
          ),
          const SizedBox(height: 18),
        ],
        MovieLogButton(
          label: error
              ? '다음 페이지 다시 시도'
              : search
              ? '검색 결과 더 보기'
              : '더 보기',
          onPressed: onLoadMore,
          color: Week09Style.accent,
          isLoading: loading,
        ),
      ],
    );
  }
}
