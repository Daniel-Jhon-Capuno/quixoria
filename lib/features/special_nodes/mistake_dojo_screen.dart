import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/difficulty_quiz_engine.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/quiz_question.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/duo_quiz_widgets.dart';
import '../../shared/widgets/quixote_2d_engine.dart';

/// Duolingo-style Quick Review & Mistake Dojo:
/// Zero-energy 5-question rapid mastery sprint pulling questions from your
/// owned books to sharpen weak spots and award Gems, XP, and +1 Energy Heart!
class MistakeDojoScreen extends StatefulWidget {
  const MistakeDojoScreen({super.key});

  @override
  State<MistakeDojoScreen> createState() => _MistakeDojoScreenState();
}

class _MistakeDojoScreenState extends State<MistakeDojoScreen> {
  late final List<QuizQuestion> _questions;
  int _index = 0;
  int _correct = 0;
  int? _picked;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _questions = _buildReviewPool();
  }

  List<QuizQuestion> _buildReviewPool() {
    final state = context.read<AppState>();
    final pool = <QuizQuestion>[];
    final owned = state.catalog.where((b) => b.isOwned).toList();
    final sourceBooks = owned.isNotEmpty ? owned : [state.activeLiterature];

    for (final book in sourceBooks) {
      for (final list in book.recallQuizzes.values) {
        for (final q in list) {
          if ((q.type == QuizType.multipleChoice || q.type == QuizType.roleplay) &&
              q.options.length >= 2) {
            pool.add(q);
          }
        }
      }
      for (final list in book.practiceQuizzes.values) {
        for (final q in list) {
          if ((q.type == QuizType.multipleChoice || q.type == QuizType.roleplay) &&
              q.options.length >= 2) {
            pool.add(q);
          }
        }
      }
    }

    if (pool.isNotEmpty) {
      final prepared = DifficultyQuizEngine.prepareQuestions(
        rawQuestions: pool,
        difficultySetting: state.profile.difficulty,
        seed: DateTime.now().millisecondsSinceEpoch,
      );
      return prepared.take(5).toList();
    }

    return const [
      QuizQuestion(
        id: 'dojo_fallback_1',
        prompt: 'Which habit best strengthens recall after reading a chapter?',
        options: [
          'Reviewing key turning points and vocabulary',
          'Closing the book immediately without reflection',
          'Skipping unfamiliar words',
          'Never revisiting previous chapters',
        ],
        correctAnswerIndex: 0,
        explanation: 'Active recall cements story details and vocabulary into long-term memory.',
      ),
    ];
  }

  void _pick(int idx) {
    if (_picked != null || _done) return;
    final q = _questions[_index];
    final right = idx == q.correctAnswerIndex;
    if (right) {
      _correct++;
      SoundService.instance.play(Sfx.correct);
    } else {
      SoundService.instance.play(Sfx.wrong);
    }
    HapticService.instance.light();
    setState(() => _picked = idx);

    Future.delayed(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      if (_index + 1 >= _questions.length) {
        final state = context.read<AppState>();
        final gems = 15 + (_correct * 5);
        final xp = 20 + (_correct * 6);
        state.addGems(gems);
        state.addLeaderboardXp(xp);
        if (_correct >= (_questions.length / 2).ceil()) {
          state.restoreEnergy(1);
        }
        SoundService.instance.play(Sfx.reward);
        setState(() => _done = true);
      } else {
        setState(() {
          _index++;
          _picked = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardBg = theme.cardTheme.color ?? theme.colorScheme.surface;
    final border = theme.dividerColor.withValues(alpha: isDark ? 0.35 : 0.45);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1C19);
    final textMuted = isDark ? Colors.white70 : const Color(0xFF5A625C);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
          child: FluidSlideFadeSwitcher(
            duration: QuixoriaMotion.phaseSwitch,
            layoutAlignment: Alignment.center,
            child: _done
                ? KeyedSubtree(
                    key: const ValueKey('dojo_done'),
                    child: _buildSummary(primary, textPrimary, textMuted),
                  )
                : KeyedSubtree(
                    key: const ValueKey('dojo_active'),
                    child: _buildQuestion(primary, cardBg, border, textPrimary, textMuted),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(
    Color primary,
    Color cardBg,
    Color border,
    Color textPrimary,
    Color textMuted,
  ) {
    final q = _questions[_index];
    final answeredRight = _picked != null && _picked == q.correctAnswerIndex;
    final answeredWrong = _picked != null && _picked != q.correctAnswerIndex;
    final useGrid = q.options.length == 4 && q.options.every((o) => o.trim().length <= 24);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Single-row Duolingo top bar: [X] [==== Progress ====] [1/5]
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.close_rounded, color: textMuted, size: 26),
              onPressed: () => Navigator.of(context).pop(),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(end: (_index + 1) / _questions.length),
                  builder: (_, val, _) => LinearProgressIndicator(
                    value: val,
                    minHeight: 15,
                    backgroundColor: border.withValues(alpha: 0.35),
                    valueColor: AlwaysStoppedAnimation<Color>(primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_index + 1}/${_questions.length}',
              style: AppTypography.labelLarge.copyWith(
                color: textMuted,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Subtle open mode label
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Mistake Dojo',
            style: AppTypography.labelMedium.copyWith(
              color: primary,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: SingleChildScrollView(
              key: ValueKey<int>(_index),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DuoMascotSpeechPrompt(
                    prompt: q.prompt,
                    pose: answeredRight
                        ? Quixote2DPose.jump
                        : (answeredWrong ? Quixote2DPose.idle : Quixote2DPose.thinking),
                    expression: answeredRight
                        ? Quixote2DExpression.excited
                        : (answeredWrong ? Quixote2DExpression.sad : Quixote2DExpression.thinking),
                  ),
                  const SizedBox(height: 22),
                  if (useGrid) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DuoStaggeredEntrance(
                            index: 0,
                            child: DuoChoiceButton(
                              text: q.options[0],
                              badgeLabel: 'A',
                              isGridCard: true,
                              isSelected: _picked == 0,
                              isAnswered: _picked != null,
                              isCorrectOption: q.correctAnswerIndex == 0,
                              onTap: _picked == null ? () => _pick(0) : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DuoStaggeredEntrance(
                            index: 1,
                            child: DuoChoiceButton(
                              text: q.options[1],
                              badgeLabel: 'B',
                              isGridCard: true,
                              isSelected: _picked == 1,
                              isAnswered: _picked != null,
                              isCorrectOption: q.correctAnswerIndex == 1,
                              onTap: _picked == null ? () => _pick(1) : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DuoStaggeredEntrance(
                            index: 2,
                            child: DuoChoiceButton(
                              text: q.options[2],
                              badgeLabel: 'C',
                              isGridCard: true,
                              isSelected: _picked == 2,
                              isAnswered: _picked != null,
                              isCorrectOption: q.correctAnswerIndex == 2,
                              onTap: _picked == null ? () => _pick(2) : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DuoStaggeredEntrance(
                            index: 3,
                            child: DuoChoiceButton(
                              text: q.options[3],
                              badgeLabel: 'D',
                              isGridCard: true,
                              isSelected: _picked == 3,
                              isAnswered: _picked != null,
                              isCorrectOption: q.correctAnswerIndex == 3,
                              onTap: _picked == null ? () => _pick(3) : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    for (int idx = 0; idx < q.options.length; idx++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DuoStaggeredEntrance(
                          index: idx,
                          child: DuoChoiceButton(
                            text: q.options[idx],
                            badgeLabel: String.fromCharCode(65 + idx),
                            isSelected: _picked == idx,
                            isAnswered: _picked != null,
                            isCorrectOption: idx == q.correctAnswerIndex,
                            onTap: _picked == null ? () => _pick(idx) : null,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(
    Color primary,
    Color textPrimary,
    Color textMuted,
  ) {
    final gems = 15 + (_correct * 5);
    final xp = 20 + (_correct * 6);
    final earnedHeart = _correct >= (_questions.length / 2).ceil();

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center_rounded, color: primary, size: 58),
            const SizedBox(height: 14),
            Text(
              'Dojo Complete!',
              style: AppTypography.displaySmall.copyWith(
                fontSize: 26,
                color: textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$_correct / ${_questions.length} mastered',
              style: AppTypography.titleMedium.copyWith(color: textMuted),
            ),
            const SizedBox(height: 14),
            Text(
              '+$gems Gems • +$xp XP${earnedHeart ? ' • +1 ❤️' : ''}',
              style: AppTypography.labelLarge.copyWith(
                color: primary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 28),
            DuoButton(
              text: 'Continue',
              variant: DuoButtonVariant.primary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
