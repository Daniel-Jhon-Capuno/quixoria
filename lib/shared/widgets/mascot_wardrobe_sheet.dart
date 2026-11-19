import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/app_theme_preset.dart';
import '../../models/mascot_wardrobe.dart';
import 'blur_dissolve_transition.dart';
import 'duo_button.dart';
import 'quixoria_dialog.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

/// Interactive Duolingo-style Mascot Dressing Room & Showcase.
///
/// Lets scholars try on, unlock, and equip live 2D vector Hats/Helms, Fluid Capes,
/// Weapons/Tomes, and Accessories while testing all 7 animation clips, all 7
/// expressions, 2.5D head-tilt parallax, synced tap-zone sound effects, and an
/// expandable Up-Close Studio stage to inspect Don Quixote's reactions in detail.
class MascotWardrobeSheet extends StatefulWidget {
  const MascotWardrobeSheet({super.key});

  static Future<void> show(BuildContext context) {
    SoundService.instance.play(Sfx.dialog);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (_) => const MascotWardrobeSheet(),
    );
  }

  @override
  State<MascotWardrobeSheet> createState() => _MascotWardrobeSheetState();
}

class _MascotWardrobeSheetState extends State<MascotWardrobeSheet> {
  MascotSlot _activeSlot = MascotSlot.hat;
  Quixote2DPose _previewPose = Quixote2DPose.idle;
  Quixote2DExpression _previewExpr = Quixote2DExpression.happy;
  bool _isStageExpanded = false;
  late Quixote2DStateMachine _stageMachine;

  String? _previewHatId;
  String? _previewCapeId;
  String? _previewWeaponId;
  String? _previewAccessoryId;
  String _stageToast = 'Tap my hat, mustache, spear, or cape — or drag to tilt!';

  @override
  void initState() {
    super.initState();
    _stageMachine = Quixote2DStateMachine(
      initialPose: _previewPose,
      initialExpression: _previewExpr,
      onSpeech: (s) {
        if (mounted) {
          setState(() => _stageToast = s);
        }
      },
    );
  }

  @override
  void dispose() {
    _stageMachine.dispose();
    super.dispose();
  }

  QuixoteWardrobe _buildPreviewWardrobe(AppState state) {
    final equipped = state.equippedMascotWardrobe;
    return equipped.copyWith(
      hatId: _previewHatId,
      capeId: _previewCapeId,
      weaponId: _previewWeaponId,
      accessoryId: _previewAccessoryId,
    );
  }

  bool get _hasPreviewOverride =>
      _previewHatId != null ||
      _previewCapeId != null ||
      _previewWeaponId != null ||
      _previewAccessoryId != null;

  void _toggleExpandedStage() {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.toggle);
    setState(() {
      _isStageExpanded = !_isStageExpanded;
      if (_isStageExpanded) {
        _stageToast = 'Up Close! Tap my hat, face, or mustache — or pick a reaction below!';
        _stageMachine.hatPopSpring.velocity -= 140;
      } else {
        _stageToast = 'Tap my hat, mustache, spear, or cape — or drag to tilt!';
      }
    });
  }

  void _selectPreviewItem(MascotCosmeticItem item) {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    setState(() {
      switch (item.slot) {
        case MascotSlot.hat:
          _previewHatId = item.id;
          _stageMachine.hatPopSpring.velocity -= 220;
          break;
        case MascotSlot.cape:
          _previewCapeId = item.id;
          _stageMachine.capeBoost = 1.1;
          break;
        case MascotSlot.weapon:
          _previewWeaponId = item.id;
          _stageMachine.actionRaysTimer = 0.9;
          break;
        case MascotSlot.accessory:
          _previewAccessoryId = item.id;
          _stageMachine.mustacheWiggle = 0.8;
          break;
      }
      _stageToast = 'Previewing ${item.name}!';
    });
  }

  void _selectExpression(Quixote2DExpression next) {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.toggle);
    setState(() {
      _previewExpr = next;
      _stageMachine.setExpression(next);
      if (next == Quixote2DExpression.excited || next == Quixote2DExpression.surprised) {
        _stageMachine.hatPopSpring.velocity -= 150;
      } else if (next == Quixote2DExpression.happy) {
        _stageMachine.mustacheWiggle = 0.7;
      } else if (next == Quixote2DExpression.determined) {
        _stageMachine.actionRaysTimer = 0.9;
      }
      _stageToast = 'Reaction: ${_exprLabel(next)}';
    });
  }

  void _cycleExpression() {
    final values = Quixote2DExpression.values;
    final next = values[(values.indexOf(_previewExpr) + 1) % values.length];
    _selectExpression(next);
  }

  String _exprLabel(Quixote2DExpression e) {
    switch (e) {
      case Quixote2DExpression.neutral:
        return 'Neutral';
      case Quixote2DExpression.happy:
        return 'Happy';
      case Quixote2DExpression.excited:
        return 'Excited ★';
      case Quixote2DExpression.thinking:
        return 'Thinking';
      case Quixote2DExpression.sad:
        return 'Sad';
      case Quixote2DExpression.surprised:
        return 'Surprised !!';
      case Quixote2DExpression.determined:
        return 'Determined';
    }
  }

  IconData _exprIcon(Quixote2DExpression e) {
    switch (e) {
      case Quixote2DExpression.neutral:
        return Icons.sentiment_neutral_rounded;
      case Quixote2DExpression.happy:
        return Icons.sentiment_very_satisfied_rounded;
      case Quixote2DExpression.excited:
        return Icons.auto_awesome_rounded;
      case Quixote2DExpression.thinking:
        return Icons.psychology_rounded;
      case Quixote2DExpression.sad:
        return Icons.sentiment_dissatisfied_rounded;
      case Quixote2DExpression.surprised:
        return Icons.bolt_rounded;
      case Quixote2DExpression.determined:
        return Icons.local_fire_department_rounded;
    }
  }

  String _poseShortLabel(Quixote2DPose p) {
    switch (p) {
      case Quixote2DPose.idle:
        return 'Idle';
      case Quixote2DPose.walking:
        return 'Walk';
      case Quixote2DPose.jump:
        return 'Jump';
      case Quixote2DPose.celebration:
        return 'Cheer';
      case Quixote2DPose.reading:
        return 'Read';
      case Quixote2DPose.thinking:
        return 'Think';
      case Quixote2DPose.checklist:
        return 'Check';
    }
  }

  Color _rarityColor(String rarity) {
    switch (rarity) {
      case 'Legendary':
        return const Color(0xFFFFB800);
      case 'Epic':
        return const Color(0xFF9333EA);
      case 'Rare':
        return const Color(0xFF1CB0F6);
      default:
        return const Color(0xFF64748B);
    }
  }

  Widget _buildExpandButton(ThemeData theme, {required bool expanded}) {
    final primary = theme.colorScheme.primary;
    final onPrimary = AppThemePreset.contrastOn(primary);
    final shadowCol = Color.alphaBlend(Colors.black.withValues(alpha: 0.34), primary);

    return GestureDetector(
      key: Key(expanded ? 'wardrobe_collapse_stage_btn' : 'wardrobe_expand_stage_btn'),
      onTap: _toggleExpandedStage,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: shadowCol,
              offset: const Offset(0, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              expanded ? Icons.close_fullscreen_rounded : Icons.open_in_full_rounded,
              size: 13.5,
              color: onPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              expanded ? 'Back' : 'Up Close',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoseRow(ThemeData theme) {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: Quixote2DPose.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, idx) {
          final p = Quixote2DPose.values[idx];
          final selected = _previewPose == p;
          final onPrimary = AppThemePreset.contrastOn(theme.colorScheme.primary);
          return GestureDetector(
            onTap: () {
              HapticService.instance.light();
              SoundService.instance.play(Sfx.tap);
              setState(() {
                _previewPose = p;
                _previewExpr = kQuixote2DClips[p]!.defaultExpression;
                _stageMachine.setPose(p, newExpression: _previewExpr);
                _stageToast = kQuixote2DClips[p]!.speech;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: selected ? theme.colorScheme.primary : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? theme.colorScheme.primary : theme.dividerColor,
                  width: 1.6,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _poseShortLabel(p),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: selected
                      ? onPrimary
                      : theme.colorScheme.onSurface.withValues(alpha: 0.80),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpandedStudio(
    BuildContext context, {
    required ThemeData theme,
    required bool isDark,
    required QuixoteWardrobe previewWardrobe,
  }) {
    final primary = theme.colorScheme.primary;
    return Container(
      key: const Key('wardrobe_expanded_stage'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.12),
          radius: 0.95,
          colors: isDark
              ? [
                  primary.withValues(alpha: 0.30),
                  theme.colorScheme.surface,
                ]
              : [
                  primary.withValues(alpha: 0.16),
                  theme.colorScheme.surface,
                ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: primary.withValues(alpha: 0.45),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            offset: const Offset(0, 4.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          // Top reaction speech banner + Back button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.92 : 0.96),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.antiqueGold.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _stageToast,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 12,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildExpandButton(theme, expanded: true),
            ],
          ),
          const SizedBox(height: 8),

          // Giant Up-Close Interactive Don Quixote Showcase
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final heroSize = math
                    .min(constraints.maxWidth * 0.90, constraints.maxHeight * 0.96)
                    .clamp(190.0, 340.0);
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle warm stage spotlight ring behind Don Quixote
                    Container(
                      width: heroSize * 0.84,
                      height: heroSize * 0.84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.antiqueGold.withValues(alpha: isDark ? 0.18 : 0.22),
                            primary.withValues(alpha: isDark ? 0.08 : 0.06),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    DonQuixote2DCharacter(
                      key: const Key('wardrobe_up_close_mascot'),
                      size: heroSize,
                      controller: _stageMachine,
                      wardrobe: previewWardrobe,
                      interactive: true,
                      pauseTickerInTests: true,
                      showShadow: true,
                    ),
                  ],
                );
              },
            ),
          ),

          // Subtle hint pill
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Tap hat, face, mustache, or spear — or drag to tilt 2.5D',
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ),

          // All 7 Reactions / Expressions Deck
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 5),
              child: Text(
                'REACTIONS',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ),
          ),
          SizedBox(
            key: const Key('wardrobe_expression_bar'),
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: Quixote2DExpression.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, idx) {
                final expr = Quixote2DExpression.values[idx];
                final selected = _previewExpr == expr;
                return GestureDetector(
                  onTap: () => _selectExpression(expr),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.antiqueGold : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? const Color(0xFFB58000) : theme.dividerColor,
                        width: 1.6,
                      ),
                      boxShadow: selected
                          ? const [
                              BoxShadow(
                                color: Color(0xFFB58000),
                                offset: Offset(0, 2.5),
                                blurRadius: 0,
                              ),
                            ]
                          : [],
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _exprIcon(expr),
                          size: 14,
                          color: selected
                              ? const Color(0xFF1F1600)
                              : theme.colorScheme.onSurface.withValues(alpha: 0.78),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _exprLabel(expr),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: selected
                                ? const Color(0xFF1F1600)
                                : theme.colorScheme.onSurface.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // All 7 Animation Clips Deck
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 5),
              child: Text(
                'ANIMATIONS',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ),
          ),
          _buildPoseRow(theme),
        ],
      ),
    );
  }

  Widget _buildStandardWardrobeBody(
    BuildContext context, {
    required AppState state,
    required ThemeData theme,
    required bool isDark,
    required QuixoteWardrobe previewWardrobe,
    required List<MascotCosmeticItem> slotItems,
  }) {
    return Column(
      key: const Key('wardrobe_standard_body'),
      children: [
        // Interactive Mascot Showcase Stage (Compact)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      theme.colorScheme.primary.withValues(alpha: 0.24),
                      theme.colorScheme.surface,
                    ]
                  : [
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                      theme.colorScheme.surface,
                    ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.antiqueGold.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        _stageToast,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Expression cycler chip
                  GestureDetector(
                    onTap: _cycleExpression,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.antiqueGold,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFB58000),
                            offset: Offset(0, 2.5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.mood_rounded, size: 13.5, color: Color(0xFF1F1600)),
                          const SizedBox(width: 3.5),
                          Text(
                            _exprLabel(_previewExpr),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1F1600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _buildExpandButton(theme, expanded: false),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 178,
                child: Center(
                  child: DonQuixote2DCharacter(
                    size: 176,
                    controller: _stageMachine,
                    wardrobe: previewWardrobe,
                    interactive: true,
                    pauseTickerInTests: true,
                    showShadow: true,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // 7 Animation Clips Switcher Row
              _buildPoseRow(theme),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Wardrobe Slot Tabs (Hats, Capes, Weapons, Accessories)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: MascotSlot.values.map((slot) {
              final isSelected = _activeSlot == slot;
              final onPrimary = AppThemePreset.contrastOn(theme.colorScheme.primary);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () {
                      HapticService.instance.light();
                      setState(() => _activeSlot = slot);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.dividerColor,
                          width: 1.8,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Color.alphaBlend(
                                    Colors.black.withValues(alpha: 0.32),
                                    theme.colorScheme.primary,
                                  ),
                                  offset: const Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ]
                            : [],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            MascotWardrobeCatalog.slotIcon(slot),
                            size: 17,
                            color: isSelected
                                ? onPrimary
                                : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            MascotWardrobeCatalog.slotLabel(slot).split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: isSelected
                                  ? onPrimary
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 10),

        // Cosmetics List for Selected Slot (Available first, Already Owned at the bottom)
        Expanded(
          child: Builder(
            builder: (context) {
              final unownedSlotItems = slotItems
                  .where((item) => !state.ownsMascotCosmetic(item.id))
                  .toList();
              final ownedSlotItems = [
                ...slotItems.where((item) => state.isMascotCosmeticEquipped(item.id)),
                ...slotItems.where(
                  (item) =>
                      state.ownsMascotCosmetic(item.id) &&
                      !state.isMascotCosmeticEquipped(item.id),
                ),
              ];

              Widget buildWardrobeRow(MascotCosmeticItem item) {
                final owned = state.ownsMascotCosmetic(item.id);
                final equipped = state.isMascotCosmeticEquipped(item.id);
                final isPreviewed = previewWardrobe.hatId == item.id ||
                    previewWardrobe.capeId == item.id ||
                    previewWardrobe.weaponId == item.id ||
                    previewWardrobe.accessoryId == item.id;
                final rarityCol = _rarityColor(item.rarity);
                final canAfford = state.profile.gems >= item.gemPrice;

                return GestureDetector(
                  onTap: () => _selectPreviewItem(item),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPreviewed
                            ? AppColors.antiqueGold
                            : (equipped
                                ? theme.colorScheme.primary
                                : theme.dividerColor),
                        width: isPreviewed || equipped ? 2.2 : 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isPreviewed
                                  ? AppColors.antiqueGold
                                  : theme.dividerColor)
                              .withValues(alpha: 0.4),
                          offset: const Offset(0, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Duolingo 3D Color Swatch Icon Tile
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [item.primaryColor, item.secondaryColor],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 1.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color.alphaBlend(
                                  Colors.black.withValues(alpha: 0.32),
                                  item.secondaryColor,
                                ),
                                offset: const Offset(0, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Icon(item.icon, color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.titleSmall.copyWith(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: rarityCol.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      item.rarity.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        color: rarityCol,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                  height: 1.25,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 94,
                          child: DuoButton(
                            height: 40,
                            isFullWidth: true,
                            text: equipped
                                ? 'Equipped'
                                : (owned ? 'Equip' : '${item.gemPrice} 💎'),
                            variant: equipped
                                ? DuoButtonVariant.outline
                                : (owned
                                    ? DuoButtonVariant.primary
                                    : (canAfford
                                        ? DuoButtonVariant.gold
                                        : DuoButtonVariant.outline)),
                            onPressed: () async {
                              if (equipped) return;
                              if (owned) {
                                state.equipMascotCosmetic(item.id);
                                setState(() {
                                  _previewHatId = null;
                                  _previewCapeId = null;
                                  _previewWeaponId = null;
                                  _previewAccessoryId = null;
                                  _stageMachine.setPose(
                                    Quixote2DPose.jump,
                                    newExpression: Quixote2DExpression.excited,
                                    autoReturn: true,
                                    returnToPose: _previewPose,
                                    returnToExpression: _previewExpr,
                                  );
                                  _stageToast = 'Equipped ${item.name}!';
                                });
                              } else {
                                if (!await ensureOnlineForTransaction(
                                  context,
                                  state,
                                  actionLabel: 'Unlocking "${item.name}"',
                                )) {
                                  if (mounted) {
                                    setState(() {
                                      _stageToast =
                                          'Connect to the internet to unlock ${item.name}!';
                                    });
                                  }
                                  return;
                                }
                                if (!mounted) return;
                                if (state.purchaseMascotCosmetic(item.id)) {
                                  setState(() {
                                    _previewHatId = null;
                                    _previewCapeId = null;
                                    _previewWeaponId = null;
                                    _previewAccessoryId = null;
                                    _stageMachine.setPose(
                                      Quixote2DPose.celebration,
                                      newExpression: Quixote2DExpression.excited,
                                      autoReturn: true,
                                      returnToPose: _previewPose,
                                      returnToExpression: _previewExpr,
                                    );
                                    _stageToast = 'Unlocked & Equipped ${item.name}!';
                                  });
                                } else {
                                  SoundService.instance.play(Sfx.wrong);
                                  HapticService.instance.error();
                                  setState(() {
                                    _stageToast =
                                        'Need ${item.gemPrice - state.profile.gems} more Gems for ${item.name}!';
                                  });
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return FluidSlideFadeSwitcher(
                duration: QuixoriaMotion.micro,
                slideDirection: 1,
                layoutAlignment: Alignment.topCenter,
                child: ListView(
                  key: ValueKey<MascotSlot>(_activeSlot),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    for (final item in unownedSlotItems) ...[
                      buildWardrobeRow(item),
                      const SizedBox(height: 10),
                    ],
                    if (ownedSlotItems.isNotEmpty) ...[
                      if (unownedSlotItems.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.35)),
                        const SizedBox(height: 12),
                      ],
                      Padding(
                        key: const Key('wardrobe_owned_section'),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Already Owned (${ownedSlotItems.length})',
                          style: AppTypography.titleSmall.copyWith(
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (final item in ownedSlotItems) ...[
                        buildWardrobeRow(item),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final previewWardrobe = _buildPreviewWardrobe(state);
    final slotItems = MascotWardrobeCatalog.itemsForSlot(_activeSlot);

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(
          top: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.45), width: 2.2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            // Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.checkroom_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Don Quixote\'s Wardrobe',
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          _isStageExpanded
                              ? 'Up-Close Reaction Studio — Tap & Drag Don Quixote'
                              : 'Live 2D Vector Outfits & Interactive Studio',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Gem counter pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.gemCyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.gemCyan.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.diamond_rounded, size: 15, color: AppColors.gemCyan),
                        const SizedBox(width: 4),
                        Text(
                          '${state.profile.gems}',
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Smooth Fluid Transition between Standard Dressing Room & Up-Close Reaction Studio
            Expanded(
              child: FluidSlideFadeSwitcher(
                duration: QuixoriaMotion.phaseSwitch,
                slideDirection: _isStageExpanded ? 1 : -1,
                layoutAlignment: Alignment.topCenter,
                child: _isStageExpanded
                    ? _buildExpandedStudio(
                        context,
                        theme: theme,
                        isDark: isDark,
                        previewWardrobe: previewWardrobe,
                      )
                    : _buildStandardWardrobeBody(
                        context,
                        state: state,
                        theme: theme,
                        isDark: isDark,
                        previewWardrobe: previewWardrobe,
                        slotItems: slotItems,
                      ),
              ),
            ),

            if (_hasPreviewOverride)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _previewHatId = null;
                      _previewCapeId = null;
                      _previewWeaponId = null;
                      _previewAccessoryId = null;
                      _stageToast = 'Reset preview to currently equipped outfit.';
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset Live Preview'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
