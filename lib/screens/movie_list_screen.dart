import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import '../view_models/load_phase.dart';
import '../view_models/paged_movies_view_model.dart';
import '../widgets/movie_archive_state.dart';
import '../widgets/movie_list_loading.dart';
import '../widgets/paged_movie_list.dart';

class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  final _scroll = ScrollController();
  bool _automatic = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_nearEnd);
  }

  void _nearEnd() {
    if (!_automatic ||
        !_scroll.hasClients ||
        !_scroll.position.hasContentDimensions ||
        _scroll.position.extentAfter > 400) {
      return;
    }
    final model = context.read<PagedMoviesViewModel>();
    if (!model.loadMoreError) model.loadNextPage();
  }

  @override
  void dispose() {
    _scroll.removeListener(_nearEnd);
    _scroll.dispose();
    super.dispose();
  }

  Widget _genre(String name, bool selected, VoidCallback onTap) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: selected ? Week09Style.accent : Week06Style.muted,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.only(right: 34),
      textStyle: Week06Style.text(
        14,
        weight: selected ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    child: Text(name),
  );

  Future<void> _selectGenres(PagedMoviesViewModel vm) async {
    final draft = vm.selectedGenreIds.toSet();
    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Week09Style.background,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .45,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '장르 필터',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '여러 장르를 선택할 수 있어요',
                    style: TextStyle(color: Week06Style.muted),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final genre in vm.genres)
                          CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(genre.name),
                            value: draft.contains(genre.id),
                            onChanged: (selected) => setSheetState(() {
                              if (selected == true) {
                                draft.add(genre.id);
                              } else {
                                draft.remove(genre.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, draft.toList()),
                    child: const Text('확인'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    await vm.selectGenres(result);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PagedMoviesViewModel>();
    if (_automatic && model.phase == LoadPhase.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nearEnd();
      });
    }
    final genres = [
      for (final id in {18, 10749, ...model.selectedGenreIds})
        for (final genre in model.genres)
          if (genre.id == id) genre,
    ];
    void refresh() {
      model.loadGenres();
      model.loadInitial();
    }

    return Scaffold(
      backgroundColor: Week09Style.background,
      appBar: Week09Style.appBar(
        '영화',
        actions: [
          PopupMenuButton<String>(
            tooltip: '영화 목록 옵션',
            icon: const Icon(Icons.more_horiz, color: Week06Style.muted),
            onSelected: (action) {
              switch (action) {
                case 'mode':
                  setState(() => _automatic = !_automatic);
                case 'genres':
                  _selectGenres(model);
                case 'refresh':
                  refresh();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'mode',
                child: Text(_automatic ? '더 보기 버튼' : '무한 스크롤'),
              ),
              PopupMenuItem(
                value: 'genres',
                enabled: model.genres.isNotEmpty,
                child: const Text('장르 다중 선택'),
              ),
              const PopupMenuItem(value: 'refresh', child: Text('새로고침')),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Week09Style.pagePadding,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 84,
              child: Row(
                children: [
                  Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _genre(
                          '전체',
                          model.selectedGenreIds.isEmpty,
                          () => model.selectGenres(const []),
                        ),
                        for (final genre in genres)
                          _genre(
                            genre.name,
                            model.selectedGenreIds.contains(genre.id),
                            () => model.selectGenres([genre.id]),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/movies/search'),
                    style: TextButton.styleFrom(
                      foregroundColor: Week09Style.accent,
                      textStyle: Week06Style.text(13, weight: FontWeight.w700),
                    ),
                    child: const Text('검색'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Expanded(
              child: switch (model.phase) {
                LoadPhase.idle || LoadPhase.loading => const MovieListLoading(),
                LoadPhase.empty => const MovieArchiveState(
                  message: '조건에 맞는 영화가 없습니다.',
                ),
                LoadPhase.error => MovieArchiveState(
                  message: '영화를 불러오지 못했습니다.',
                  onRetry: refresh,
                ),
                LoadPhase.success => RefreshIndicator(
                  onRefresh: model.loadInitial,
                  child: PagedMovieList(
                    model: model,
                    controller: _scroll,
                    automatic: _automatic,
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
