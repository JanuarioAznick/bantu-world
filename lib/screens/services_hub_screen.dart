import 'package:flutter/material.dart';

import '../data/mozambican_corpus.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/accessibility_sheet.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/bantu_wave_banner.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_auth_sheet.dart';

/// Fashionable Main Service Hub ("Separador de Serviços") directly aligned with
/// the BantuWorld brand poster: Dicionário, Bíblia, Tradutor & Outros Serviços,
/// plus user account onboarding, quick voice/training shortcuts & wave footer.
class ServicesHubScreen extends StatelessWidget {
  final AppController controller;

  const ServicesHubScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final user = controller.currentUser;
    final activeLang = controller.selectedLanguage;
    final dictWords = controller.dictionaryEntriesForLanguage(activeLang.code);
    final wordOfDay = dictWords.isNotEmpty ? dictWords.first : null;

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fashionable Welcome & User Account Card
            _AccountHeroBanner(
              controller: controller,
              isDark: isDark,
              resp: resp,
              userName: user?.fullName,
              userProvince: user?.province,
              activeLanguageName: activeLang.name,
            ),
            const SizedBox(height: 22),

            // Deep Forest Green Capsule Header (inspired directly by reference visual)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: resp.isCompact ? 16 : 22,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                gradient: BantuColors.deepGreenGradient,
                borderRadius: BorderRadius.circular(999),
                border: isDark
                    ? Border.all(color: BantuColors.hcAccent, width: 1.5)
                    : null,
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: BantuColors.forestDeep.withValues(alpha: 0.16),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '1',
                      style: TextStyle(
                        color: BantuColors.forestDeep,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Separador de Serviços • BANTUWORLD',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Navegue facilmente entre todas as ferramentas linguísticas e culturais moçambicanas numa experiência simples, elegante e acessível.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            // The 4 Iconic Color-Coded Service Cards (1 col on ultra-tight 150%, 2x2 on mobile, 4-across on desktop)
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 14.0;
                final int cols;
                if (constraints.maxWidth >= 960) {
                  cols = 4;
                } else if (constraints.maxWidth >= 340 && !resp.isTightLayout) {
                  cols = 2;
                } else {
                  cols = 1;
                }
                final cardWidth = cols == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - gap * (cols - 1)) / cols;

                final cards = [
                  _ServiceTileCard(
                    title: 'Dicionário',
                    description:
                        'Consulta de palavras e seus significados nas línguas moçambicanas.',
                    accentColor: BantuColors.dictionaryGreen,
                    softTint: BantuColors.mintSoft,
                    badgeCount: '${dictWords.length} palavras',
                    iconWidget: _DictionaryIconBadge(isDark: isDark),
                    onTap: () => controller.setTab(1),
                  ),
                  _ServiceTileCard(
                    title: 'Bíblia',
                    description:
                        'Acesso aos conteúdos bíblicos por livro, capítulo e versículo.',
                    accentColor: BantuColors.bibleAmber,
                    softTint: BantuColors.bibleAmberSoft,
                    badgeCount: 'Livro • Cap • Vers',
                    iconWidget: _BibleIconBadge(isDark: isDark),
                    onTap: () => controller.setTab(2),
                  ),
                  _ServiceTileCard(
                    title: 'Tradutor',
                    description:
                        'Tradução comparativa entre línguas locais, Português e Inglês.',
                    accentColor: BantuColors.translatorBlue,
                    softTint: BantuColors.translatorBlueSoft,
                    badgeCount: 'MZ ↔ PT ↔ EN',
                    iconWidget: _TranslatorIconBadge(isDark: isDark),
                    onTap: () => controller.setTab(3),
                  ),
                  _ServiceTileCard(
                    title: 'Outros serviços',
                    description:
                        'Estúdio de Voz, Treino de Leitura, Mapa de Línguas e novidades.',
                    accentColor: BantuColors.servicesPurple,
                    softTint: BantuColors.servicesPurpleSoft,
                    badgeCount: 'Voz • Treino • +',
                    iconWidget: const _OtherServicesIconBadge(),
                    onTap: () => controller.setTab(4),
                  ),
                ];

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: cards
                      .map((card) => SizedBox(width: cardWidth, child: card))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 24),

            // Quick Fashion Shortcuts Strip (Voice, Voice Trainer, Accessibility)
            Text(
              'ATALHOS INTELIGENTES',
              style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.3),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuickShortcutPill(
                  icon: Icons.interpreter_mode_rounded,
                  color: BantuColors.sunsetOrange,
                  label: 'Seminários & Reuniões Ao Vivo',
                  onTap: () => controller.openOtherService(0),
                ),
                _QuickShortcutPill(
                  icon: Icons.school_rounded,
                  color: BantuColors.servicesPurple,
                  label:
                      'Treinar Minha Voz (${controller.trainedPatterns.length})',
                  onTap: () => controller.openOtherService(1),
                ),
                _QuickShortcutPill(
                  icon: Icons.accessibility_new_rounded,
                  color: BantuColors.dictionaryGreen,
                  label: 'Acessibilidade & Áudio',
                  onTap: () => AccessibilitySheet.show(context, controller),
                ),
              ],
            ),

            // Word of the Day Showcase Card
            if (wordOfDay != null) ...[
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(resp.isCompact ? 16 : 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark
                        ? BantuColors.hcGreen
                        : BantuColors.emeraldVibrant.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BantuColors.mintSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'PALAVRA EM DESTAQUE • ${activeLang.name.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: BantuColors.forestDeep,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ouvir pronúncia',
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              controller.speakText(wordOfDay.portugueseWord),
                          icon: const Icon(
                            Icons.volume_up_rounded,
                            color: BantuColors.emeraldVibrant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      wordOfDay.localWord,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 24,
                        color: isDark
                            ? BantuColors.hcGreen
                            : BantuColors.forestDeep,
                      ),
                    ),
                    if (wordOfDay.phoneticHint != null)
                      Text(
                        '/${wordOfDay.phoneticHint}/',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'PT: ${wordOfDay.portugueseWord}   •   EN: ${wordOfDay.englishWord}',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () => controller.setTab(1),
                      icon: const Icon(Icons.menu_book_rounded, size: 17),
                      label: Text(
                        'Explorar todas as ${dictWords.length} palavras em ${activeLang.name}',
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            const BantuWaveFooter(),
          ],
        ),
      ),
    );
  }
}

class _AccountHeroBanner extends StatelessWidget {
  final AppController controller;
  final bool isDark;
  final BantuResponsive resp;
  final String? userName;
  final String? userProvince;
  final String activeLanguageName;

  const _AccountHeroBanner({
    required this.controller,
    required this.isDark,
    required this.resp,
    required this.userName,
    required this.userProvince,
    required this.activeLanguageName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLoggedIn = userName != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(resp.isCompact ? 16 : 22),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
          width: isDark ? 1.5 : 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: BantuColors.forestDeep.withValues(alpha: 0.06),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BantuLogoBadge(
                    size: 54,
                    showWordmark: false,
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isLoggedIn
                              ? 'Olá, $userName!'
                              : 'Bem-vindo ao BANTUWORLD',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: resp.isCompact ? 19 : 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isLoggedIn
                              ? '$userProvince • Língua activa: $activeLanguageName'
                              : 'Línguas moçambicanas, mais perto de todos.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isLoggedIn)
                OutlinedButton.icon(
                  onPressed: () => UserAuthSheet.show(
                    context,
                    controller,
                    startInRegisterMode: false,
                  ),
                  icon: const Icon(Icons.person_rounded, size: 18),
                  label: const Text('Meu Perfil'),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => UserAuthSheet.show(
                        context,
                        controller,
                        startInRegisterMode: true,
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Criar Conta'),
                    ),
                    OutlinedButton(
                      onPressed: () => UserAuthSheet.show(
                        context,
                        controller,
                        startInRegisterMode: false,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Entrar'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          const BantuAccentStrip(height: 4),
          const SizedBox(height: 12),

          // Active language selector quick row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Língua activa:',
                style: theme.textTheme.labelSmall,
              ),
              ...MozambicanCorpus.languages.take(5).map((l) {
                final selected = l.code == controller.selectedLanguageCode;
                return ChoiceChip(
                  selected: selected,
                  selectedColor:
                      isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                  label: Text(
                    l.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? (isDark ? Colors.black : Colors.white)
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  onSelected: (_) => controller.setSelectedLanguage(l.code),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

class _ServiceTileCard extends StatelessWidget {
  final String title;
  final String description;
  final Color accentColor;
  final Color softTint;
  final String badgeCount;
  final Widget iconWidget;
  final VoidCallback onTap;

  const _ServiceTileCard({
    required this.title,
    required this.description,
    required this.accentColor,
    required this.softTint,
    required this.badgeCount,
    required this.iconWidget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: 'Abrir serviço $title: $description',
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? accentColor.withValues(alpha: 0.85)
                    : accentColor.withValues(alpha: 0.45),
                width: 1.6,
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top soft icon showcase
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: isDark
                        ? accentColor.withValues(alpha: 0.20)
                        : softTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: iconWidget,
                ),
                const SizedBox(height: 14),
                // Signature colored capsule title pill (matching reference graphic!)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 12.8,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? accentColor.withValues(alpha: 0.22)
                        : softTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeCount,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : accentColor,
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
}

class _DictionaryIconBadge extends StatelessWidget {
  final bool isDark;
  const _DictionaryIconBadge({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BantuColors.emeraldVibrant, BantuColors.dictionaryGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: const Text(
        'Aa',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 22,
        ),
      ),
    );
  }
}

class _BibleIconBadge extends StatelessWidget {
  final bool isDark;
  const _BibleIconBadge({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3E2D1D), Color(0xFF1F160E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BantuColors.goldBright, width: 1.5),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_rounded,
        color: BantuColors.goldBright,
        size: 28,
      ),
    );
  }
}

class _TranslatorIconBadge extends StatelessWidget {
  final bool isDark;
  const _TranslatorIconBadge({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2F80ED), BantuColors.translatorBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.translate_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }
}

class _OtherServicesIconBadge extends StatelessWidget {
  const _OtherServicesIconBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(
            decoration: BoxDecoration(
              color: BantuColors.emeraldVibrant,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: BantuColors.goldBright,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: BantuColors.sunsetOrange,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: BantuColors.forestDeep,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickShortcutPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _QuickShortcutPill({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? color : color.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
