import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/models/tmdb_movie_dto.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/favorite_detail_view_model.dart';
import '../view_models/movie_detail_view_model.dart';
import '../view_models/submit_status.dart';
import '../widgets/common_app_bar.dart';
import '../widgets/rating_dialog.dart';
import 'movie_detail_actions.dart';
import 'movie_detail_header.dart';
import 'movie_detail_info.dart';
import 'movie_synopsis.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  double? _myRating;
  FavoriteDetailViewModel? _favoriteViewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewModel = context.read<FavoriteDetailViewModel>();
    if (identical(_favoriteViewModel, viewModel)) return;
    _favoriteViewModel = viewModel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_favoriteViewModel, viewModel)) return;
      viewModel.load();
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _openRatingDialog() async {
    final viewModel = context.read<MovieDetailViewModel>();
    final favoriteViewModel = context.read<FavoriteDetailViewModel>();
    if (!viewModel.canRate) {
      _showSnackBar('먼저 로그인해 주세요.');
      return;
    }

    var savedScore = 0;
    final showFavoriteOption =
        favoriteViewModel.hasLoadedStatus && !favoriteViewModel.isFavorite;
    final saved = await showDialog<Object?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingDialog(
        showAddToFavorite: showFavoriteOption,
        onSubmit: (score, comment, addToFavorites) async {
          await viewModel.submitRating(
            score: score,
            comment: comment,
            useMovieRecord: showFavoriteOption,
            addToFavorites: addToFavorites,
          );
          if (viewModel.sessionCleared) {
            throw RatingSubmitException('', silent: true);
          }
          if (viewModel.submitStatus != SubmitStatus.success) {
            throw RatingSubmitException(
              viewModel.submitMessage ?? '저장에 실패했습니다.',
              closeDialog: viewModel.dismissSubmitDialog,
            );
          }
          savedScore = score;
        },
      ),
    );

    if (!mounted || saved == null) return;

    if (saved == true) {
      setState(() => _myRating = savedScore.toDouble());
      _showSnackBar('평점을 저장했습니다.');
      await favoriteViewModel.load();
      return;
    }

    if (saved is String && saved.isNotEmpty) {
      _showSnackBar(saved);
      await favoriteViewModel.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieDetailViewModel>();
    final movie = viewModel.movie;
    final canRate = viewModel.canRate;

    return Scaffold(
      appBar: CommonAppBar(
        title: '영화 상세',
        centerTitle: true,
        titleStyle: AppTextStyles.titleMedium.copyWith(
          color: AppColors.violet,
          fontWeight: FontWeight.w700,
        ),
        onBack: _goBack,
      ),
      body: _MovieDetailBody(movie: movie),
      bottomNavigationBar: MovieDetailActions(
        myRating: _myRating,
        onRatingPressed: canRate
            ? _openRatingDialog
            : () => _showSnackBar('먼저 로그인해 주세요.'),
      ),
    );
  }
}

class _FavoriteErrorBanner extends StatelessWidget {
  const _FavoriteErrorBanner();

  @override
  Widget build(BuildContext context) {
    return Consumer<FavoriteDetailViewModel>(
      builder: (context, viewModel, _) {
        final message = viewModel.errorMessage;
        if (message == null || viewModel.isLoading || viewModel.isSaving) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MovieDetailBody extends StatelessWidget {
  const _MovieDetailBody({required this.movie});

  final TmdbMovieDto movie;

  @override
  Widget build(BuildContext context) {
    final overview = movie.overview.trim().isEmpty
        ? '줄거리 정보가 없어요.'
        : movie.overview;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MovieDetailHeader(posterPath: movie.posterPath),
          MovieDetailInfo(movie: movie),
          const Divider(height: 1, color: AppColors.outline),
          MovieSynopsis(synopsis: overview),
          const _FavoriteErrorBanner(),
        ],
      ),
    );
  }
}
