import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import '../view_models/load_phase.dart';
import '../view_models/paged_movies_view_model.dart';
import '../widgets/movie_archive_state.dart';
import '../widgets/movie_list_loading.dart';
import '../widgets/paged_movie_list.dart';

class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final _input = TextEditingController();
  Timer? _debounce;

  void _onChanged(String text) {
    _debounce?.cancel();
    context.read<PagedMoviesViewModel>().prepareQuery(text);
    if (text.trim().isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _submit(text);
    });
  }

  void _submit(String text) {
    _debounce?.cancel();
    context.read<PagedMoviesViewModel>().submitQuery(text);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PagedMoviesViewModel>();
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Week09Style.border),
    );
    return Scaffold(
      backgroundColor: Week09Style.background,
      appBar: Week09Style.appBar(
        '영화 검색',
        onBack: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/movies');
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Week09Style.pagePadding,
            18,
            Week09Style.pagePadding,
            0,
          ),
          child: Column(
            children: [
              TextField(
                controller: _input,
                textInputAction: TextInputAction.search,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: _onChanged,
                onSubmitted: _submit,
                style: Week06Style.text(14),
                decoration: InputDecoration(
                  hintText: '검색어 예시',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: border,
                  enabledBorder: border,
                  focusedBorder: border.copyWith(
                    borderSide: const BorderSide(color: Week09Style.accent),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  suffixIcon:
                      model.phase == LoadPhase.error ||
                          model.phase == LoadPhase.empty
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: TextButton(
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              _submit(_input.text);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: Week09Style.accent,
                              textStyle: Week06Style.text(
                                13,
                                weight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('검색'),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: switch (model.phase) {
                  LoadPhase.idle => const SizedBox.shrink(),
                  LoadPhase.loading => const MovieListLoading(),
                  LoadPhase.empty => const MovieArchiveState(
                    message: '검색 결과가 없습니다.',
                    alignment: Alignment(0, -.33),
                  ),
                  LoadPhase.error => MovieArchiveState(
                    message: '검색 결과를 불러오지 못했습니다.',
                    onRetry: model.loadInitial,
                    alignment: const Alignment(0, -.41),
                  ),
                  LoadPhase.success => PagedMovieList(
                    key: ValueKey(model.query),
                    model: model,
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
