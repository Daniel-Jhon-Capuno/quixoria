import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../data/special_nodes_data.dart';
import '../../models/literature.dart';
import '../../models/quest_level.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_quiz_widgets.dart';
import '../../shared/widgets/quixote_2d_engine.dart';

/// Tactile 5-pair Word Match Blitz on the Quest Map.
/// Tap a literary term on the left and its matching meaning on the right;
/// all mastered pairs are added straight into the user's Word Bank!
class WordMatchBlitzScreen extends StatefulWidget {
  final Literature literature;
  final QuestLevel level;

  const WordMatchBlitzScreen({
    super.key,
    required this.literature,
    required this.level,
  });

  @override
  State<WordMatchBlitzScreen> createState() => _WordMatchBlitzScreenState();
}

class _WordMatchBlitzScreenState extends State<WordMatchBlitzScreen> {
  late final List<MapEntry<String, String>> _pairs;
  late final List<int> _rightOrder;

  int? _selectedLeft;
  int? _selectedRight;
  int? _wrongLeft;
  int? _wrongRight;
  final Set<int> _matchedIds = {};
  int _mistakes = 0;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _pairs = SpecialNodesData.wordPairsForBook(widget.literature).entries.toList();
    _rightOrder = List.generate(_pairs.length, (i) => i);
    _rightOrder.shuffle(Random(widget.literature.id.hashCode ^ 0x33C));
  }

  void _tapLeft(int pairIndex) {
    if (_completed || _matchedIds.contains(pairIndex)) return;
    context.read<AppState>().triggerHaptic();
    setState(() {
      _wrongLeft = null;
      _wrongRight = null;
      _selectedLeft = pairIndex;
    });
    _evaluatePair();
  }

  void _tapRight(int pairIndex) {
    if (_completed || _matchedIds.contains(pairIndex)) return;
    context.read<AppState>().triggerHaptic();
    setState(() {
      _wrongLeft = null;
      _wrongRight = null;
      _selectedRight = pairIndex;
    });
    _evaluatePair();
  }

  void _evaluatePair() {
    if (_selectedLeft == null || _selectedRight == null) return;
    final left = _selectedLeft!;
    final right = _selectedRight!;
    final state = context.read<AppState>();

    if (left == right) {
      SoundService.instance.playComboCorrect(_matchedIds.length + 1);
      state.triggerHaptic();
      setState(() {
        _matchedIds.add(left);
        _selectedLeft = null;
        _selectedRight = null;
      });
      if (_matchedIds.length == _pairs.length) {
        _finishBlitz();
      }
    } else {
      SoundService.instance.play(Sfx.wrong);
      state.triggerHaptic();
      setState(() {
        _mistakes++;
        _wrongLeft = left;
        _wrongRight = right;
        _selectedLeft = null;
        _selectedRight = null;
      });
      Future.delayed(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        setState(() {
          _wrongLeft = null;
          _wrongRight = null;
        });
      });
    }
  }

  int get _gemsEarned => _mistakes == 0 ? 40 : (_mistakes <= 2 ? 30 : 20);
  int get _xpEarned => _mistakes == 0 ? 45 : 30;

  void _finishBlitz() {
    if (_completed) return;
    final state = context.read<AppState>();
    SoundService.instance.play(Sfx.reward);

    for (final p in _pairs) {
      state.addOrUpdateVocabCard(
        word: p.key,
        definition: p.value,
        example: 'Mastered in ${widget.literature.title} Word Match Blitz.',
        literatureId: widget.literature.id,
        literatureTitle: widget.literature.title,
      );
    }

    state.addGems(_gemsEarned);
    state.addLeaderboardXp(_xpEarned);
    state.completeQuestLevel(
      literatureId: widget.literature.id,
      levelId: widget.level.id,
      isPerfectScore: _mistakes == 0,
    );

    setState(() => _completed = true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgTop = isDark ? const Color(0xFF0E1D1B) : const Color(0xFFF6FBF9);
    final bgBot = isDark ? const Color(0xFF142826) : const Color(0xFFE7F4EF);
    final textPrimary = isDark ? Colors.white : const Color(0xFF132A24);
    final textMuted = isDark ? Colors.white70 : const Color(0xFF4B6B62);
    final accent = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, bgBot],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Single clean Duolingo top bar: [X] [==== Progress ====] [2/5]
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: textMuted, size: 26),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: _pairs.isEmpty
                              ? 0.0
                              : (_matchedIds.length / _pairs.length).clamp(0.0, 1.0),
                          minHeight: 14,
                          backgroundColor: accent.withValues(alpha: 0.16),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${_matchedIds.length}/${_pairs.length}',
                      style: AppTypography.labelLarge.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Expanded(
                  child: FluidSlideFadeSwitcher(
                    duration: QuixoriaMotion.phaseSwitch,
                    layoutAlignment: Alignment.topCenter,
                    child: _completed
                        ? KeyedSubtree(
                            key: const ValueKey('blitz_done'),
                            child: _buildVictoryCard(accent, textPrimary, textMuted),
                          )
                        : Column(
                            key: const ValueKey('blitz_active'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'WORD MATCH BLITZ',
                                style: AppTypography.labelSmall.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DuoMascotSpeechPrompt(
                                prompt: 'Tap the matching pairs',
                                accentColor: accent,
                                pose: _wrongLeft != null
                                    ? Quixote2DPose.idle
                                    : (_matchedIds.isNotEmpty
                                        ? Quixote2DPose.jump
                                        : Quixote2DPose.thinking),
                                expression: _wrongLeft != null
                                    ? Quixote2DExpression.sad
                                    : (_matchedIds.isNotEmpty
                                        ? Quixote2DExpression.excited
                                        : Quixote2DExpression.happy),
                              ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: _pairs.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, row) {
                                    final leftIdx = row;
                                    final rightIdx = _rightOrder[row];
                                    return Row(
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: _MatchTile(
                                            text: _pairs[leftIdx].key,
                                            isBold: true,
                                            isDark: isDark,
                                            accent: accent,
                                            isMatched: _matchedIds.contains(leftIdx),
                                            isSelected: _selectedLeft == leftIdx,
                                            isWrong: _wrongLeft == leftIdx,
                                            onTap: () => _tapLeft(leftIdx),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 6,
                                          child: _MatchTile(
                                            text: _pairs[rightIdx].value,
                                            isBold: false,
                                            isDark: isDark,
                                            accent: accent,
                                            isMatched: _matchedIds.contains(rightIdx),
                                            isSelected: _selectedRight == rightIdx,
                                            isWrong: _wrongRight == rightIdx,
                                            onTap: () => _tapRight(rightIdx),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVictoryCard(Color accent, Color textPrimary, Color textMuted) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 58, color: accent),
            const SizedBox(height: 14),
            Text(
              _mistakes == 0 ? 'FLAWLESS LEXICON!' : 'WORDS MASTERED!',
              style: AppTypography.displaySmall.copyWith(
                color: textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '+$_gemsEarned Gems  •  +$_xpEarned XP',
              style: AppTypography.titleSmall.copyWith(
                color: accent,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.antiqueGold,
                  foregroundColor: const Color(0xFF1F1600),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: const Text('RETURN TO MAP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final String text;
  final bool isBold;
  final bool isDark;
  final Color accent;
  final bool isMatched;
  final bool isSelected;
  final bool isWrong;
  final VoidCallback onTap;

  const _MatchTile({
    required this.text,
    required this.isBold,
    required this.isDark,
    required this.accent,
    required this.isMatched,
    required this.isSelected,
    required this.isWrong,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isMatched
        ? const Color(0xFF22C55E).withValues(alpha: 0.16)
        : isWrong
            ? const Color(0xFFEF4444).withValues(alpha: 0.2)
            : isSelected
                ? accent.withValues(alpha: 0.24)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white);

    final border = isMatched
        ? const Color(0xFF22C55E)
        : isWrong
            ? const Color(0xFFEF4444)
            : isSelected
                ? accent
                : accent.withValues(alpha: 0.25);

    final lipColor = isMatched
        ? Colors.transparent
        : Color.alphaBlend(Colors.black.withValues(alpha: isDark ? 0.42 : 0.18), border);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      margin: EdgeInsets.only(bottom: isMatched ? 0 : 4.0),
      constraints: const BoxConstraints(minHeight: 74),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: isSelected || isWrong ? 2.4 : 1.7),
        boxShadow: isMatched
            ? const []
            : [
                BoxShadow(
                  color: lipColor,
                  offset: const Offset(0, 4.0),
                  blurRadius: 0,
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isMatched ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Center(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: (isBold ? AppTypography.titleSmall : AppTypography.bodySmall)
                    .copyWith(
                  color: isMatched
                      ? const Color(0xFF22C55E)
                      : (isDark ? Colors.white : const Color(0xFF132A24)),
                  fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
                  decoration: isMatched ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
