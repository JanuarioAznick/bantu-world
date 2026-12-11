import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/accessibility_sheet.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';
import 'explore_screen.dart';
import 'parallel_bible_screen.dart';
import 'translator_screen.dart';
import 'voice_studio_screen.dart';
import 'voice_trainer_screen.dart';

/// Adaptive Main Shell:
/// - Compact/Mobile (< 740px): Responsive AppBar + floating pill bottom navigation
/// - Tablet/Desktop (>= 740px): Branded side NavigationRail (extended on desktop)
///   + centered content frame with zero overflow across all orientations & text scales.
class HomeShell extends StatelessWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  static const _destinations = [
    (icon: Icons.translate_rounded, label: 'Traduzir'),
    (icon: Icons.menu_book_rounded, label: 'Bíblia'),
    (icon: Icons.mic_rounded, label: 'Voz'),
    (icon: Icons.school_rounded, label: 'Treinar'),
    (icon: Icons.explore_rounded, label: 'Explorar'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final resp = BantuResponsive.of(context);

        final pages = IndexedStack(
          index: controller.selectedTab,
          children: [
            TranslatorScreen(controller: controller),
            ParallelBibleScreen(controller: controller),
            VoiceStudioScreen(controller: controller),
            VoiceTrainerScreen(controller: controller),
            ExploreScreen(controller: controller),
          ],
        );

        // Tablet & Desktop adaptive layout with branded side NavigationRail
        if (resp.useNavigationRail) {
          final extended = resp.extendNavigationRail;
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  _BantuSideRail(
                    controller: controller,
                    extended: extended,
                    isDark: isDark,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _WideTopBar(
                          controller: controller,
                          isDark: isDark,
                          showBrand: !extended,
                        ),
                        Expanded(child: pages),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Compact & Mobile adaptive layout
        final hideAccessibleLabel = resp.isTightLayout;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: resp.isShortLandscape ? 54 : 66,
            titleSpacing: resp.isCompact ? 14 : 20,
            title: BantuLogoBadge(
              size: resp.isCompact || resp.isShortLandscape ? 36 : 42,
              showWordmark: true,
              showTagline: !resp.isTightLayout && !resp.isShortLandscape,
            ),
            actions: [
              Semantics(
                button: true,
                label: 'Abrir opções de acessibilidade',
                child: Padding(
                  padding: EdgeInsets.only(right: resp.isCompact ? 10 : 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => AccessibilitySheet.show(context, controller),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: hideAccessibleLabel ? 10 : 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? BantuColors.hcAccent.withValues(alpha: 0.18)
                            : BantuColors.mintSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? BantuColors.hcAccent
                              : BantuColors.emeraldVibrant
                                  .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.accessibility_new_rounded,
                            size: 19,
                            color: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.forestDeep,
                          ),
                          if (!hideAccessibleLabel) ...[
                            const SizedBox(width: 5),
                            Text(
                              'Acessível',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? BantuColors.hcAccent
                                    : BantuColors.forestDeep,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              pages,

              // Fashionable floating pill bottom navigation bar
              Positioned(
                left: resp.isCompact ? 10 : 16,
                right: resp.isCompact ? 10 : 16,
                bottom: resp.isShortLandscape ? 8 : 14,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: resp.isCompact ? 6 : 8,
                          vertical: resp.isShortLandscape ? 6 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0E2116)
                              : BantuColors.forestDeep,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.emeraldVibrant
                                    .withValues(alpha: 0.3),
                            width: isDark ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  BantuColors.forestDeep.withValues(alpha: 0.28),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          children: List.generate(_destinations.length, (i) {
                            final d = _destinations[i];
                            final selected = controller.selectedTab == i;
                            final showPillLabel = selected &&
                                !resp.isTightLayout &&
                                resp.width >= 380;
                            return Expanded(
                              flex: showPillLabel ? 2 : 1,
                              child: _NavPillItem(
                                icon: d.icon,
                                label: d.label,
                                selected: selected,
                                showLabel: showPillLabel,
                                compact: resp.isCompact || resp.isShortLandscape,
                                onTap: () => controller.setTab(i),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BantuSideRail extends StatelessWidget {
  final AppController controller;
  final bool extended;
  final bool isDark;

  const _BantuSideRail({
    required this.controller,
    required this.extended,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final railWidth = extended ? 248.0 : 88.0;

    return Container(
      width: railWidth,
      decoration: BoxDecoration(
        gradient: isDark ? null : BantuColors.deepGreenGradient,
        color: isDark ? const Color(0xFF0C1D13) : null,
        border: Border(
          right: BorderSide(
            color: isDark
                ? BantuColors.hcAccent
                : BantuColors.emeraldVibrant.withValues(alpha: 0.25),
            width: isDark ? 1.5 : 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 18 : 12,
              20,
              extended ? 18 : 12,
              16,
            ),
            child: BantuLogoBadge(
              size: extended ? 44 : 48,
              showWordmark: extended,
              showTagline: extended,
              lightOnDark: true,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: BantuAccentStrip(height: 3),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: extended ? 14 : 12),
              itemCount: HomeShell._destinations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = HomeShell._destinations[idx];
                final selected = controller.selectedTab == idx;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: 'Aba ${item.label}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => controller.setTab(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: extended ? 14 : 0,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        gradient:
                            selected ? BantuColors.warmAccentGradient : null,
                        color: selected
                            ? null
                            : Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: extended
                          ? Row(
                              children: [
                                Icon(
                                  item.icon,
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 14.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Tooltip(
                              message: item.label,
                              child: Center(
                                child: Icon(
                                  item.icon,
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                  size: 24,
                                ),
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Bottom Accessibility Shortcut inside Side Rail
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 14 : 12,
              12,
              extended ? 14 : 12,
              18,
            ),
            child: Semantics(
              button: true,
              label: 'Abrir opções de acessibilidade',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => AccessibilitySheet.show(context, controller),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: extended ? 14 : 0,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: BantuColors.goldBright.withValues(alpha: 0.55),
                    ),
                  ),
                  child: extended
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.accessibility_new_rounded,
                              color: BantuColors.goldBright,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Acessível',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Tooltip(
                          message: 'Acessibilidade',
                          child: Center(
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              color: BantuColors.goldBright,
                              size: 22,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WideTopBar extends StatelessWidget {
  final AppController controller;
  final bool isDark;
  final bool showBrand;

  const _WideTopBar({
    required this.controller,
    required this.isDark,
    required this.showBrand,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = controller.selectedLanguage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF284735) : BantuColors.borderSubtle,
          ),
        ),
      ),
      child: Row(
        children: [
          if (showBrand) ...[
            const BantuLogoBadge(size: 34, showWordmark: true),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Text(
              'Língua activa: ${lang.name} (${lang.region}) • ${controller.allPassages.length} passagens no corpus',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () => AccessibilitySheet.show(context, controller),
            icon: const Icon(Icons.accessibility_new_rounded, size: 18),
            label: const Text('Acessível'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool showLabel;
  final bool compact;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.showLabel,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Aba $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            gradient: selected ? BantuColors.warmAccentGradient : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? Colors.white : Colors.white70,
              ),
              if (showLabel) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
