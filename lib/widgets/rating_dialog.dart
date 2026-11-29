import 'package:flutter/material.dart';

import '../data/models/rating_request.dart';
import 'movie_rating_input.dart';
import 'movielog_button.dart';

class RatingSubmitException implements Exception {
  RatingSubmitException(
    this.message, {
    this.closeDialog = false,
    this.silent = false,
  });

  final String message;
  final bool closeDialog;
  final bool silent;
}

class RatingDialog extends StatefulWidget {
  const RatingDialog({
    super.key,
    this.initialScore = 0,
    this.initialComment,
    this.showAddToFavorite = false,
    required this.onSubmit,
  });

  final int initialScore;
  final String? initialComment;
  final bool showAddToFavorite;
  final Future<void> Function(int score, String? comment, bool addToFavorites)
  onSubmit;

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  late int _score = widget.initialScore;
  late final _commentController = TextEditingController(
    text: widget.initialComment ?? '',
  );
  bool _addToFavorite = false;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Text('평점을 남겨주세요'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MovieRatingInput(
                rating: _score.toDouble(),
                enabled: !_isSubmitting,
                onChanged: (value) =>
                    setState(() => _score = validateServerScore(value)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _commentController,
                maxLines: 3,
                maxLength: 500,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(hintText: '코멘트를 남겨보세요 (선택)'),
              ),
              if (widget.showAddToFavorite)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _addToFavorite,
                  onChanged: _isSubmitting
                      ? null
                      : (value) =>
                            setState(() => _addToFavorite = value ?? false),
                  title: const Text('즐겨찾기에도 추가'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(_errorText!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
        actions: [
          MovieLogButton(
            label: '취소',
            onPressed: _isSubmitting
                ? null
                : () => Navigator.pop(context, false),
          ),
          MovieLogButton(
            label: '확인',
            isLoading: _isSubmitting,
            onPressed: _score > 0 && !_isSubmitting ? _onConfirm : null,
          ),
        ],
      ),
    );
  }

  Future<void> _onConfirm() async {
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final trimmed = _commentController.text.trim();
    if (trimmed.length > 500) {
      setState(() {
        _isSubmitting = false;
        _errorText = '코멘트는 500자 이하로 입력해 주세요.';
      });
      return;
    }
    try {
      await widget.onSubmit(
        _score,
        trimmed.isEmpty ? null : trimmed,
        widget.showAddToFavorite && _addToFavorite,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on RatingSubmitException catch (error) {
      if (!mounted || error.silent) return;
      if (error.closeDialog) {
        Navigator.pop(context, error.message);
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorText = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = '저장하지 못했습니다. 잠시 후 다시 시도해 주세요.';
      });
    }
  }
}
