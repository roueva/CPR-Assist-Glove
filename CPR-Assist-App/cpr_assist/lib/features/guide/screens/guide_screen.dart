import 'package:cpr_assist/features/guide/screens/quiz_screen.dart';
import 'package:cpr_assist/features/guide/widgets/guide_visuals.dart';
import 'package:flutter/material.dart';
import 'package:cpr_assist/core/core.dart';

// ─────────────────────────────────────────────────────────────────────────────
// guide_screen.dart
//
// Hub-and-detail CPR reference. No login required.
//
// Structure:
//   GuideScreen                     ← hub with chain-of-survival banner + cards
//   _ChainOfSurvivalScreen          ← chain image · survival chart · 4 links
//   _GuideDetailScreen              ← single-scroll pushed-screen shell
//   _GuideTabbedDetailScreen        ← tabbed pushed-screen shell (dense hubs)
//   _CompressionsDetailScreen       ← tabbed: hands · rate & depth · breathing
//   _AedDetailScreen                ← tabbed: use it · pads · special cases
//   _QuickStepsDetailScreen         ← decision flowchart
//   _SpecialSituationsDetailScreen  ← children (photos, depth chart, changes)
//                                      + drowning/pregnancy/overdose/hypothermia
//   _StopRecoveryDetailScreen       ← fatigue chart · when to stop · recovery
//
// Detail screens are built from figure cards: one visual (chart, diagram or
// illustration) with a title, a short caption and an optional source line.
// Charts and diagrams live in guide_visuals.dart. Image credits for the
// Commons illustrations are in assets/icons/guide/CREDITS.md.
//
// Shared widgets:
//   _Figure         ← white card: title · visual · caption · extras · source
//   _FigureImage    ← illustration with its credit line underneath
//   _Steps          ← short numbered list inside a figure
//   _IconList       ← icon + title + one-line note rows, divided
//   _Note           ← unboxed icon + sentence between figures
//   _AedStepsGrid   ← six AED pictogram steps, 3 × 2
//   _ChainStepList  ← chain-of-survival timeline rail
//   _WhenToStopCard ← keep-going / stop-when two-column comparison
// ─────────────────────────────────────────────────────────────────────────────

// Credit lines shown under each Commons illustration.
const String _creditBlausen = 'BruceBlaus · CC BY-SA 4.0';
const String _creditRama = 'Rama · CC BY-SA 3.0 FR';
const String _creditAed = 'GoTheMean · CC0';
const String _sourceErc = 'Source: ERC Guidelines 2025';

// ═══════════════════════════════════════════════════════════════════════════════
// GuideScreen — hub
// ═══════════════════════════════════════════════════════════════════════════════

class GuideScreen extends StatelessWidget {
  final Function(int)? onTabTapped;
  const GuideScreen({super.key, this.onTabTapped});

  @override
  Widget build(BuildContext context) {
    final bottomPad = context.safeBottom;

    return Scaffold(
      backgroundColor: AppColors.screenBgGrey,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              bottomPad + AppSpacing.xxl,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Chain of survival banner ──────────────────────────────
                _ChainBanner(
                  onTap: () => context.push(const _ChainOfSurvivalScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),

                // ── Hero card: Compressions & breathing ───────────────────
                _HubCard(
                  assetPath: 'assets/icons/guide/hub_compressions.png',
                  placeholderIcon: Icons.favorite_rounded,
                  placeholderColor: AppColors.primary,
                  overlayColor: AppColors.primary,
                  title: 'Compressions & breathing',
                  heroHeight: AppSpacing.guideHubHeroH,
                  onTap: () => context.push(const _CompressionsDetailScreen()),
                ),
                const SizedBox(height: AppSpacing.sm),

                // ── Row: AED + Quick steps ────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _HubCard(
                        assetPath: 'assets/icons/guide/hub_aed.png',
                        placeholderIcon: Icons.bolt_rounded,
                        placeholderColor: AppColors.warning,
                        overlayColor: AppColors.hubOverlayAed,
                        title: 'AED',
                        heroHeight: AppSpacing.guideHubSmH,
                        imageScale: 0.9,
                        imageAlignment: Alignment.center,
                        onTap: () => context.push(const _AedDetailScreen()),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _HubCard(
                        assetPath: 'assets/icons/guide/hub_steps.png',
                        placeholderIcon: Icons.format_list_numbered_rounded,
                        placeholderColor: AppColors.primaryAlt,
                        overlayColor: AppColors.primary,
                        title: 'Quick steps',
                        heroHeight: AppSpacing.guideHubSmH,
                        onTap: () =>
                            context.push(const _QuickStepsDetailScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // ── Row: Pediatric + Stop & Recovery ─────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _HubCard(
                        assetPath: 'assets/icons/guide/hub_pediatric.png',
                        placeholderIcon: Icons.child_care_rounded,
                        placeholderColor: AppColors.pediatric,
                        overlayColor: AppColors.hubOverlayPediatric,
                        title: 'Special situations',
                        heroHeight: AppSpacing.guideHubSmH,
                        onTap: () =>
                            context.push(const _SpecialSituationsDetailScreen()),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _HubCard(
                        assetPath: 'assets/icons/guide/hub_recovery.png',
                        placeholderIcon: Icons.airline_seat_flat_rounded,
                        placeholderColor: AppColors.success,
                        overlayColor: AppColors.hubOverlayRecovery,
                        title: 'Stop & recovery',
                        heroHeight: AppSpacing.guideHubSmH,
                        onTap: () =>
                            context.push(const _StopRecoveryDetailScreen()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),

                // ── Knowledge quiz ────────────────────────────────────────
                _HubCard(
                  assetPath: 'assets/icons/guide/hub_quiz.png',
                  placeholderIcon: Icons.quiz_rounded,
                  placeholderColor: AppColors.primaryAlt,
                  overlayColor: AppColors.primary,
                  title: 'Test your knowledge',
                  heroHeight: AppSpacing.guideHubSmH,
                  onTap: () => context.push(const QuizScreen()),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ChainBanner — chain of survival photo banner at the top of the hub
// ─────────────────────────────────────────────────────────────────────────────

class _ChainBanner extends StatelessWidget {
  final VoidCallback? onTap;
  const _ChainBanner({this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Container(                                          // ← NEW
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowCard,
                blurRadius: 12,
                spreadRadius: 0,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            child: Stack(
          children: [
            SizedBox(
              height: AppSpacing.guideChainBannerH,
              width: double.infinity,
              child: Image.asset(
                'assets/icons/guide/chain_of_survival.png',
                fit: BoxFit.contain,
                alignment: Alignment.center,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.primaryLight,
                  alignment: Alignment.center,
                  child: const Icon(Icons.link_rounded,
                      size: AppSpacing.iconXl, color: AppColors.primary),
                ),
              ),
            ),
            // Source credit — bottom right
            Positioned(
              right: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: Text(
                '© ERC Guidelines 2025',
                style: AppTypography.badge(
                    size: 6, color: AppColors.textSecondary.withValues(alpha: 0.6)),
              ),
            ),
          ],
            ),
          ),
        ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HubCard — photo card with gradient overlay, title, subtitle, chevron
// ─────────────────────────────────────────────────────────────────────────────

class _HubCard extends StatelessWidget {
  final String assetPath;
  final IconData placeholderIcon;
  final Color placeholderColor;
  final Color overlayColor;
  final String title;
  final String? subtitle;
  final double heroHeight;
  final double imageScale;
  final Alignment imageAlignment;
  final VoidCallback onTap;

  const _HubCard({
    required this.assetPath,
    required this.placeholderIcon,
    required this.placeholderColor,
    required this.overlayColor,
    required this.title,
    this.subtitle,
    required this.heroHeight,
    this.imageScale = 1.0,
    this.imageAlignment = Alignment.center,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Container(                                          // ← NEW outer container
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowCard,
                blurRadius: 8,
                spreadRadius: 0,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(                                        // ← same as before
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            child: Stack(
          children: [
            // Photo
              SizedBox(
              height: heroHeight,
              width: double.infinity,
              child: ColoredBox(
                color: AppColors.white,
                child: Transform.scale(
                  scale: imageScale,
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                    alignment: imageAlignment,
                    errorBuilder: (_, __, ___) => Container(
                      color: placeholderColor.withValues(alpha: 0.1),
                      alignment: Alignment.center,
                      child: Icon(placeholderIcon,
                          size: AppSpacing.iconXl,
                          color: placeholderColor.withValues(alpha: 0.5)),
                    ),
                  ),
                ),
              ),
            ),
            // Gradient overlay — dark at bottom
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.transparent,
                      overlayColor.withValues(alpha: 0.82),
                    ],
                    stops: const [0.55, 1.0],
                  ),
                ),
              ),
            ),
            // Text content
              Positioned(
                left: AppSpacing.sm + AppSpacing.xs,
                right: AppSpacing.xl,
                bottom: subtitle != null ? AppSpacing.sm + AppSpacing.xs : AppSpacing.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyMedium(
                          size: 14, color: AppColors.textOnDark),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTypography.body(
                            size: 11,
                            color: AppColors.textOnDark.withValues(alpha: 0.82)),
                        maxLines: 2,
                      ),
                    ],
                  ],
                ),
              ),
            // Chevron
            Positioned(
              right: AppSpacing.sm,
              top: AppSpacing.sm,
              child: Container(
                width: AppSpacing.iconBoxSize - AppSpacing.xxs,
                height: AppSpacing.iconBoxSize - AppSpacing.xxs,
                decoration: BoxDecoration(
                  color: AppColors.textOnDark.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  size: AppSpacing.iconMd,
                  color: AppColors.textOnDark,
                ),
              ),
            ),
          ],
            ),
          ),
        ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// _GuideDetailScreen — reusable pushed-screen shell
// ═══════════════════════════════════════════════════════════════════════════════

class _GuideDetailScreen extends StatelessWidget {
  final String title;
  final Color accentColor;
  final List<Widget> children;

  const _GuideDetailScreen({
    required this.title,
    required this.accentColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenBgGrey,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: AppColors.shadowDefault,
        toolbarHeight: AppSpacing.headerHeight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary, size: AppSpacing.iconMd),
          onPressed: () => context.pop(),
        ),
        title: Text(title, style: AppTypography.heading(size: 18)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppSpacing.xxxs),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              height: AppSpacing.xxxs,
              width: AppSpacing.guideAccentBarW,
              margin: const EdgeInsets.only(
                  left: AppSpacing.xxl + AppSpacing.xxl,
                  bottom: AppSpacing.xxs),
              decoration: AppDecorations.pill(
                  bg: accentColor, radius: AppSpacing.chipRadius),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          top: AppSpacing.sm,
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: context.safeBottom + AppSpacing.xxl,
        ),
        children: _spaced(children),
      ),
    );
  }
}

/// Inserts the standard gap between top-level blocks of a detail screen.
List<Widget> _spaced(List<Widget> blocks) => [
      for (var i = 0; i < blocks.length; i++) ...[
        if (i > 0) const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        blocks[i],
      ],
    ];

// ═══════════════════════════════════════════════════════════════════════════════
// _GuideTabbedDetailScreen — pushed-screen shell with a segmented TabBar,
// for hubs dense enough to split into topics (Compressions, AED).
// TabBar styling mirrors _TabBarWidget in session_results_layout.dart.
// ═══════════════════════════════════════════════════════════════════════════════

class _GuideTabbedDetailScreen extends StatefulWidget {
  final String title;
  final Color accentColor;
  final List<String> tabLabels;
  final List<List<Widget>> tabChildren;

  const _GuideTabbedDetailScreen({
    required this.title,
    required this.accentColor,
    required this.tabLabels,
    required this.tabChildren,
  });

  @override
  State<_GuideTabbedDetailScreen> createState() =>
      _GuideTabbedDetailScreenState();
}

class _GuideTabbedDetailScreenState extends State<_GuideTabbedDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.tabChildren.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenBgGrey,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: AppColors.shadowDefault,
        toolbarHeight: AppSpacing.headerHeight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary, size: AppSpacing.iconMd),
          onPressed: () => context.pop(),
        ),
        title: Text(widget.title, style: AppTypography.heading(size: 18)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: DecoratedBox(
              decoration: AppDecorations.card(),
              child: TabBar(
                controller: _tabController,
                labelColor: widget.accentColor,
                unselectedLabelColor: AppColors.textDisabled,
                indicatorColor: widget.accentColor,
                indicatorWeight: 2.5,
                dividerColor: AppColors.divider,
                labelStyle:
                    AppTypography.badge(size: 11, color: widget.accentColor),
                unselectedLabelStyle:
                    AppTypography.badge(size: 11, color: AppColors.textDisabled),
                tabs: [for (final l in widget.tabLabels) Tab(text: l)],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                for (final children in widget.tabChildren)
                  ListView(
                    padding: EdgeInsets.only(
                      top: AppSpacing.sm + AppSpacing.xs,
                      left: AppSpacing.md,
                      right: AppSpacing.md,
                      bottom: context.safeBottom + AppSpacing.xxl,
                    ),
                    children: _spaced(children),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Chain of survival
// ═══════════════════════════════════════════════════════════════════════════════

class _ChainOfSurvivalScreen extends StatelessWidget {
  const _ChainOfSurvivalScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideDetailScreen(
      title: 'Chain of survival',
      accentColor: AppColors.primary,
      children: [
        _Figure(
          visual: _FigureImage(
            assetPath: 'assets/icons/guide/chain_of_survival.png',
            credit: '© ERC Guidelines 2025',
            height: AppSpacing.guideChainBannerH,
          ),
          caption: 'Survival depends on every link. A bystander controls '
              'the first two.',
        ),
        _Figure(
          title: 'Every minute counts',
          visual: GuideSurvivalChart(),
          caption: 'Without CPR the chance of survival drops by up to 10% '
              'each minute. CPR slows that drop until an AED arrives.',
          source: 'Larsen et al. 1993 · ERC Guidelines 2025 · illustrative',
        ),
        _Figure(
          title: 'The four links',
          visual: _ChainStepList(steps: [
            _ChainStepData(
              color: AppColors.warning,
              icon: Icons.phone_in_talk_rounded,
              title: 'Recognise & call',
              timeTarget: 'First 1–2 minutes',
              points: [
                'Unresponsive and not breathing normally means cardiac arrest',
                'Call 112 on speaker and start CPR',
                'Point at people: "You, call 112. You, get the AED"',
              ],
            ),
            _ChainStepData(
              color: AppColors.primary,
              icon: Icons.favorite_rounded,
              title: 'CPR & defibrillation',
              timeTarget: 'Within 2–3 minutes of collapse',
              points: [
                '30 compressions, 2 breaths, 100–120 /min, 5–6 cm deep',
                'Attach the AED as soon as it arrives',
                'Only pause when the AED tells you to',
              ],
            ),
            _ChainStepData(
              color: AppColors.emergency,
              icon: Icons.local_hospital_rounded,
              title: 'Advanced care',
              timeTarget: 'From EMS arrival',
              points: [
                'EMS takes over airway, drugs and monitoring',
                'Hospital care stabilises heart and brain',
              ],
            ),
            _ChainStepData(
              color: AppColors.success,
              icon: Icons.self_improvement_rounded,
              title: 'Recovery',
              timeTarget: 'Hours to months',
              points: [
                'Rehabilitation for body, memory and mood',
                'Support for survivors and for the bystanders who helped',
              ],
            ),
          ]),
          source: _sourceErc,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN 1 — Compressions & breathing
// ═══════════════════════════════════════════════════════════════════════════════

class _CompressionsDetailScreen extends StatelessWidget {
  const _CompressionsDetailScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideTabbedDetailScreen(
      title: 'Compressions & breathing',
      accentColor: AppColors.primary,
      tabLabels: ['HANDS', 'RATE & DEPTH', 'BREATHING'],
      tabChildren: [
        // ── Tab 1: Hand placement ────────────────────────────────────────
        [
          _Figure(
            title: 'Where to push',
            visual: _FigureImage(
              assetPath: 'assets/icons/guide/detail_hand_placement.png',
            ),
            caption: 'Heel of one hand on the lower half of the breastbone, '
                'in the centre of the chest. Other hand on top, fingers '
                'interlaced and lifted.',
          ),
          _Figure(
            title: 'How to push',
            visual: _FigureImage(
              assetPath: 'assets/icons/guide/guide_posture.jpg',
              credit: _creditBlausen,
            ),
            after: [
              _Steps(items: [
                'Kneel beside the chest',
                'Shoulders straight above your hands',
                'Arms locked. Push with your body weight, not your arms',
              ]),
            ],
          ),
          _Note(
            icon: Icons.warning_amber_rounded,
            color: AppColors.warning,
            text: 'Stay on the breastbone. Pushing on the ribs or the tip of '
                'the breastbone risks fractures.',
          ),
        ],

        // ── Tab 2: Rate & depth ──────────────────────────────────────────
        [
          _Figure(
            title: 'What good compressions look like',
            visual: GuideCompressionWaveChart(),
            caption: 'Push 5–6 cm down, then let the chest rise all the way '
                'back up. Do not lean on it between pushes.',
            source: _sourceErc,
          ),
          _Figure(
            title: 'How fast',
            visual: GuideRateScale(),
            caption: 'About two pushes per second. Count aloud or keep a '
                'song at the right tempo in your head.',
          ),
        ],

        // ── Tab 3: Breathing ─────────────────────────────────────────────
        [
          _Figure(
            title: 'One 30 : 2 cycle',
            visual: GuideCycleStrip(),
            caption: 'Keep the pause for breaths short. Compressions stop '
                'the blood flowing only while you are not pushing.',
          ),
          _Figure(
            title: 'Rescue breaths',
            visual: _FigureImage(
              assetPath: 'assets/icons/guide/guide_airway.jpg',
              credit: _creditBlausen,
            ),
            after: [
              _Steps(color: AppColors.primaryAlt, items: [
                'Head tilt, chin lift to open the airway',
                'Pinch the nose and seal your lips over theirs',
                'Blow for about 1 s until the chest rises',
                'Give 2 breaths, then go straight back to compressions',
              ]),
            ],
          ),
          _Note(
            icon: Icons.info_outline_rounded,
            color: AppColors.primary,
            text: 'Untrained or unwilling to give breaths? Do continuous '
                'compressions. They still save lives.',
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN 2 — AED
// ═══════════════════════════════════════════════════════════════════════════════

class _AedDetailScreen extends StatelessWidget {
  const _AedDetailScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideTabbedDetailScreen(
      title: 'AED',
      accentColor: AppColors.warning,
      tabLabels: ['USE IT', 'PADS', 'SPECIAL CASES'],
      tabChildren: [
        // ── Tab 1: Find it + use it ─────────────────────────────────────
        [
          _Figure(
            title: 'Find one',
            visual: _FigureImage(
              assetPath: 'assets/icons/guide/guide_aed.jpg',
              credit: _creditAed,
            ),
            caption: 'AEDs hang in marked cases in public places. The AED '
                'map in this app shows the nearest one. Anyone can use it. '
                'It only shocks if the heart needs it.',
          ),
          _Figure(
            title: 'Use it — follow the voice prompts',
            visual: _AedStepsGrid(),
          ),
          _Note(
            icon: Icons.favorite_rounded,
            color: AppColors.primary,
            text: 'Restart CPR straight after the shock. Leave the pads on. '
                'The AED checks again every 2 minutes.',
          ),
        ],

        // ── Tab 2: Pad placement ─────────────────────────────────────────
        [
          _Figure(
            title: 'Adult',
            visual: GuidePadDiagram(),
            caption: 'Pad 1 below the right collarbone. Pad 2 on the left '
                'side, below the armpit. Drawn facing the patient, so their '
                'right is on your left.',
            source: 'Pad positions per ERC Guidelines 2025',
          ),
          _Figure(
            title: 'Small child or infant',
            visual: GuidePadDiagram(layout: GuidePadLayout.child),
            caption: 'Use child pads if the kit has them. Front and back, so '
                'the pads never touch each other.',
          ),
          _Note(
            icon: Icons.warning_amber_rounded,
            color: AppColors.warning,
            text: 'Dry the chest. Remove medication patches and anything '
                'metal under the pads, like a bra underwire.',
          ),
        ],

        // ── Tab 3: Special cases ─────────────────────────────────────────
        [
          _Figure(
            title: 'Watch out for',
            visual: _IconList(color: AppColors.warning, items: [
              _IconItem(
                icon: Icons.favorite_border_rounded,
                title: 'Pacemaker / ICD',
                note: 'A lump under the skin. Keep the pad at least 8 cm away.',
              ),
              _IconItem(
                icon: Icons.water_drop_outlined,
                title: 'Wet skin',
                note: 'Dry the chest. Move them off standing water if you can.',
              ),
              _IconItem(
                icon: Icons.pregnant_woman_rounded,
                title: 'Pregnant',
                note: 'The AED is safe. Use it as normal.',
              ),
              _IconItem(
                icon: Icons.content_cut_rounded,
                title: 'Hairy chest',
                note: 'Shave quickly if the kit has a razor.',
              ),
              _IconItem(
                icon: Icons.child_care_rounded,
                title: 'Children and infants',
                note: 'Child pads if available. Adult pads are better than '
                    'no shock.',
              ),
            ]),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN 3 — Quick steps
// ═══════════════════════════════════════════════════════════════════════════════

class _QuickStepsDetailScreen extends StatelessWidget {
  const _QuickStepsDetailScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideDetailScreen(
      title: 'Quick steps',
      accentColor: AppColors.primary,
      children: [
        _Figure(
          title: 'What to do',
          visual: GuideDecisionFlow(),
          source: _sourceErc,
        ),
        _Note(
          icon: Icons.swap_horiz_rounded,
          color: AppColors.primary,
          text: 'More than one rescuer? Swap every 2 minutes to keep '
              'compressions strong.',
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN 4 — Special situations
// ═══════════════════════════════════════════════════════════════════════════════

class _SpecialSituationsDetailScreen extends StatelessWidget {
  const _SpecialSituationsDetailScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideDetailScreen(
      title: 'Special situations',
      accentColor: AppColors.pediatric,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Figure(
                visual: _FigureImage(
                  assetPath: 'assets/icons/guide/guide_infant.jpg',
                  credit: _creditBlausen,
                  height: AppSpacing.guideHubSmH,
                ),
                caption: 'Infant: 2 fingers on the breastbone',
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Figure(
                visual: _FigureImage(
                  assetPath: 'assets/icons/guide/guide_child_breath.jpg',
                  credit: _creditBlausen,
                  height: AppSpacing.guideHubSmH,
                ),
                caption: 'Child: 5 rescue breaths first',
              ),
            ),
          ],
        ),
        _Figure(
          title: 'How deep, by age',
          visual: GuideDepthByAgeChart(),
          caption: 'For infants and children, push at least one third of '
              'the chest depth.',
          source: _sourceErc,
        ),
        _Figure(
          title: 'What changes for infants and children',
          visual: _IconList(color: AppColors.pediatric, items: [
            _IconItem(
              icon: Icons.air_rounded,
              title: 'Start with 5 rescue breaths',
              note: 'Children usually arrest because of a breathing problem, '
                  'so oxygen comes first.',
            ),
            _IconItem(
              icon: Icons.repeat_rounded,
              title: 'Then 15 : 2',
              note: '15 compressions, 2 breaths.',
            ),
            _IconItem(
              icon: Icons.child_care_rounded,
              title: 'Gentler breaths',
              note: 'Infant: small puffs over mouth and nose. Child: just '
                  'enough to make the chest rise.',
            ),
            _IconItem(
              icon: Icons.bolt_rounded,
              title: 'AED',
              note: 'Child pads if available, front and back. Adult pads are '
                  'better than no shock.',
            ),
          ]),
          source: _sourceErc,
        ),
        _Figure(
          title: 'Other situations',
          visual: _IconList(color: AppColors.pediatric, items: [
            _IconItem(
              icon: Icons.waves_rounded,
              title: 'Drowning',
              note: 'Give 5 rescue breaths before compressions. The cause is '
                  'usually lack of oxygen.',
            ),
            _IconItem(
              icon: Icons.pregnant_woman_rounded,
              title: 'Pregnancy',
              note: 'Push the bump gently to her left to take pressure off '
                  'the big vein, then continue standard CPR.',
            ),
            _IconItem(
              icon: Icons.medication_outlined,
              title: 'Opioid overdose',
              note: 'Give naloxone if you have it, but never pause '
                  'compressions to do so.',
            ),
            _IconItem(
              icon: Icons.ac_unit_rounded,
              title: 'Hypothermia / cold water',
              note: 'Look for normal breathing for up to a full minute '
                  'before starting compressions. Breathing can be very slow '
                  'in the cold.',
            ),
          ]),
          source: _sourceErc,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN 5 — Stop & recovery
// ═══════════════════════════════════════════════════════════════════════════════

class _StopRecoveryDetailScreen extends StatelessWidget {
  const _StopRecoveryDetailScreen();

  @override
  Widget build(BuildContext context) {
    return const _GuideDetailScreen(
      title: 'Stop & recovery',
      accentColor: AppColors.success,
      children: [
        _WhenToStopCard(),
        _Figure(
          title: 'Why swap every 2 minutes',
          visual: GuideFatigueChart(),
          caption: 'Compressions get shallower within 1–2 minutes, usually '
              'without the rescuer noticing. Swap before that happens.',
          source: 'Ochoa et al. 1998 · illustrative',
        ),
        _Figure(
          title: 'Recovery position',
          visual: _FigureImage(
            assetPath: 'assets/icons/guide/guide_recovery.jpg',
            credit: _creditRama,
            height: AppSpacing.guideHubSmH,
          ),
          caption: 'Only when the person is unresponsive but breathing '
              'normally. It keeps the airway open.',
          after: [
            _Steps(color: AppColors.success, items: [
              'Roll them onto their side',
              'Bend the top knee forward so they cannot roll back',
              'Tilt the head back slightly to keep the airway open',
              'Keep checking breathing until help arrives',
            ]),
          ],
        ),
        _Note(
          icon: Icons.favorite_rounded,
          color: AppColors.success,
          text: 'Breathing stops? Roll them onto their back and restart CPR.',
        ),
        _Note(
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
          text: 'Suspected spinal injury? Do not move them unless their life '
              'is in immediate danger.',
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

// ─────────────────────────────────────────────────────────────────────────────
// _Figure — white card: title · visual · caption · extras · source
// ─────────────────────────────────────────────────────────────────────────────

class _Figure extends StatelessWidget {
  final String? title;
  final Widget? visual;
  final String? caption;
  final List<Widget> after;
  final String? source;

  const _Figure({
    this.title,
    this.visual,
    this.caption,
    this.after = const [],
    this.source,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[
      if (title != null)
        Text(title!, style: AppTypography.subheading(size: 15)),
      if (visual != null) visual!,
      if (caption != null)
        Text(caption!,
            style: AppTypography.body(size: 13, color: AppColors.textSecondary)),
      ...after,
      if (source != null) Text(source!, style: AppTypography.caption()),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            blocks[i],
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _FigureImage — illustration on white with its credit line underneath.
// A missing asset collapses to nothing instead of a grey placeholder.
// ─────────────────────────────────────────────────────────────────────────────

class _FigureImage extends StatelessWidget {
  final String assetPath;
  final String? credit;
  final double height;

  const _FigureImage({
    required this.assetPath,
    this.credit,
    this.height = AppSpacing.guideFigureImageH,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadiusMd),
          child: Image.asset(
            assetPath,
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
        if (credit != null)
          Text(credit!,
              textAlign: TextAlign.right,
              style: AppTypography.label(size: 9, color: AppColors.textDisabled)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _Steps — short numbered list inside a figure
// ─────────────────────────────────────────────────────────────────────────────

class _Steps extends StatelessWidget {
  final List<String> items;
  final Color color;

  const _Steps({required this.items, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(
                bottom: i == items.length - 1 ? 0 : AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSpacing.iconMd,
                  height: AppSpacing.iconMd,
                  alignment: Alignment.center,
                  decoration: AppDecorations.iconCircle(bg: color),
                  child: Text('${i + 1}',
                      style: AppTypography.badge(
                          size: 11, color: AppColors.textOnDark)),
                ),
                const SizedBox(width: AppSpacing.sm + AppSpacing.xxs),
                Expanded(
                  child: Text(items[i], style: AppTypography.bodyMedium(size: 13)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _IconList — icon + title + one-line note rows, separated by dividers
// ─────────────────────────────────────────────────────────────────────────────

class _IconItem {
  final IconData icon;
  final String title;
  final String note;

  const _IconItem({required this.icon, required this.title, required this.note});
}

class _IconList extends StatelessWidget {
  final List<_IconItem> items;
  final Color color;

  const _IconList({required this.items, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            const Divider(
              height: AppSpacing.lg,
              thickness: AppSpacing.dividerThickness,
              color: AppColors.divider,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppSpacing.iconBoxSize,
                height: AppSpacing.iconBoxSize,
                decoration: AppDecorations.iconRounded(
                    bg: color.withValues(alpha: 0.1)),
                child: Icon(items[i].icon,
                    size: AppSpacing.iconSm, color: color),
              ),
              const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(items[i].title,
                        style: AppTypography.bodyMedium(size: 13)),
                    Text(items[i].note,
                        style: AppTypography.body(
                            size: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _Note — unboxed icon + sentence between figures (replaces the old
// info / warning / success banners)
// ─────────────────────────────────────────────────────────────────────────────

class _Note extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _Note({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSpacing.iconSm, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text,
                style: AppTypography.body(
                    size: 13, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _AedStepsGrid — six AED pictogram steps, 3 × 2
// ─────────────────────────────────────────────────────────────────────────────

class _AedStepsGrid extends StatelessWidget {
  const _AedStepsGrid();

  static const _steps = [
    (Icons.power_settings_new_rounded, 'Switch it on', AppColors.success),
    (Icons.checkroom_rounded, 'Bare and dry the chest', AppColors.primary),
    (Icons.sticky_note_2_outlined, 'Stick on the pads', AppColors.warning),
    (Icons.front_hand_rounded, 'Stand clear', AppColors.emergency),
    (Icons.bolt_rounded, 'Shock if told to', AppColors.emergency),
    (Icons.favorite_rounded, 'Restart CPR', AppColors.primary),
  ];

  static const int _perRow = 3;

  Widget _step(int i) {
    final (icon, label, color) = _steps[i];
    return Column(
      children: [
        Container(
          width: AppSpacing.touchTargetMin,
          height: AppSpacing.touchTargetMin,
          decoration: AppDecorations.iconCircle(bg: color.withValues(alpha: 0.12)),
          child: Icon(icon, size: AppSpacing.iconMd, color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('${i + 1}. $label',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium(size: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < _steps.length / _perRow; row++) ...[
          if (row > 0) const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < _perRow; col++)
                Expanded(child: _step(row * _perRow + col)),
            ],
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ChainStepList — connected vertical timeline for the four links, drawn
// inside one figure card rather than as four separate cards.
// ─────────────────────────────────────────────────────────────────────────────

class _ChainStepData {
  final Color color;
  final IconData icon;
  final String title;
  final String timeTarget;
  final List<String> points;

  const _ChainStepData({
    required this.color,
    required this.icon,
    required this.title,
    required this.timeTarget,
    required this.points,
  });
}

class _ChainStepList extends StatelessWidget {
  final List<_ChainStepData> steps;

  const _ChainStepList({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _ChainStepRow(data: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }
}

class _ChainStepRow extends StatelessWidget {
  final _ChainStepData data;
  final bool isLast;

  const _ChainStepRow({required this.data, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSpacing.guideStepRail,
            child: Column(
              children: [
                Container(
                  width: AppSpacing.guideStepRail,
                  height: AppSpacing.guideStepRail,
                  decoration: AppDecorations.iconCircle(bg: data.color),
                  child: Icon(data.icon,
                      size: AppSpacing.iconSm, color: AppColors.textOnDark),
                ),
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 1.5,
                        color: data.color.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.title,
                      style: AppTypography.bodyMedium(
                          size: 14, color: AppColors.textPrimary)),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: AppSpacing.iconXxs, color: data.color),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(data.timeTarget,
                          style: AppTypography.label(
                              size: 11, color: data.color)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _BulletList(color: data.color, items: data.points),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _BulletRow / _BulletList — dot bullets (chain links, when-to-stop)
// ─────────────────────────────────────────────────────────────────────────────

class _BulletRow extends StatelessWidget {
  final Color color;
  final String title;

  const _BulletRow({required this.color, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Container(
            width: AppSpacing.xs + AppSpacing.xxs,
            height: AppSpacing.xs + AppSpacing.xxs,
            decoration: AppDecorations.dot(color),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(title,
              style:
                  AppTypography.body(size: 13, color: AppColors.textPrimary)),
        ),
      ],
    );
  }
}

class _BulletList extends StatelessWidget {
  final List<String> items;
  final Color color;

  const _BulletList({
    required this.items,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _BulletRow(color: color, title: items[i]),
          if (i < items.length - 1) const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _WhenToStopCard
// ─────────────────────────────────────────────────────────────────────────────

/// Two-column "keep going / stop" comparison — side-by-side tinted panels
/// read faster at a glance than one card with an internal divider.
class _WhenToStopCard extends StatelessWidget {
  const _WhenToStopCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                color: AppColors.successBg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.play_circle_outline_rounded,
                            size: AppSpacing.iconSm, color: AppColors.success),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text('Keep going while',
                              style: AppTypography.label(
                                  size: 12, color: AppColors.success)),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _BulletList(
                      color: AppColors.success,
                      items: [
                        'No AED available yet or AED is analysing',
                        'No clear signs of life or normal breathing',
                        'You are still physically able',
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(width: 1, color: AppColors.divider),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                color: AppColors.primaryLight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_outline_rounded,
                            size: AppSpacing.iconSm, color: AppColors.primary),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text('Stop when',
                              style: AppTypography.label(
                                  size: 12, color: AppColors.primary)),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _BulletList(
                      color: AppColors.primary,
                      items: [
                        'EMS takes over care',
                        'Person begins breathing normally',
                        'You cannot safely continue',
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
