import 'package:flutter/material.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/accessibility_sheet.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';

/// Explore, Languages Catalog, Editorial Mission, Access Tiers,
/// Community Contribution ("A sua língua importa"), and Accessibility Hub.
/// Fully responsive:
/// - 1 / 2 / 3-column adaptive Languages catalog grid (mobile / tablet / desktop)
/// - Side-by-side Access & Feedback cards on wide viewports
/// - Zero overflow even at 320px width + 150% accessibility text scale
class ExploreScreen extends StatefulWidget {
  final AppController controller;

  const ExploreScreen({super.key, required this.controller});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _suggestionCtrl = TextEditingController();

  @override
  void dispose() {
    _suggestionCtrl.dispose();
    super.dispose();
  }

  void _submitSuggestion() {
    final text = _suggestionCtrl.text.trim();
    if (text.isEmpty) return;
    widget.controller.addCommunitySuggestion(text);
    _suggestionCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BantuColors.forestDeep,
        content: Text(
          'Obrigado! A sua sugestão linguística foi registada na comunidade BantuWorld.',
        ),
      ),
    );
  }

  Widget _buildAccessibilityBanner(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    final iconBox = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: BantuColors.warmAccentGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.accessibility_new_rounded,
        color: Colors.white,
        size: 26,
      ),
    );

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Central de Acessibilidade',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 2),
        Text(
          'Letra ${(widget.controller.textScale * 100).round()}% • ${widget.controller.highContrast ? "Alto Contraste" : "Tema Editorial"} • ${widget.controller.autoReadTranslations ? "Auto-Áudio ON" : "Áudio sob pedido"}',
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
        ),
      ],
    );

    final actionButton = FilledButton(
      onPressed: () => AccessibilitySheet.show(context, widget.controller),
      style: FilledButton.styleFrom(
        backgroundColor:
            isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
        foregroundColor: isDark ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: const Text('Ajustar'),
    );

    return Container(
      padding: EdgeInsets.all(resp.isCompact ? 16 : 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
          width: isDark ? 1.5 : 1,
        ),
      ),
      child: resp.isTightLayout
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    iconBox,
                    const SizedBox(width: 12),
                    Expanded(child: infoColumn),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: actionButton),
              ],
            )
          : Row(
              children: [
                iconBox,
                const SizedBox(width: 14),
                Expanded(child: infoColumn),
                const SizedBox(width: 12),
                actionButton,
              ],
            ),
    );
  }

  Widget _buildLanguageCard(
    ThemeData theme,
    bool isDark,
    MozambicanLanguage lang,
  ) {
    final isSelected = widget.controller.selectedLanguageCode == lang.code;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? BantuColors.emeraldVibrant
              : (isDark ? const Color(0xFF395944) : BantuColors.borderSubtle),
          width: isSelected ? 1.8 : 1,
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
              Text(lang.name, style: theme.textTheme.titleLarge),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: lang.isFreeTier
                      ? BantuColors.mintSoft
                      : BantuColors.peachSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  lang.isFreeTier ? 'Gratuito' : 'Comunidade+',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: lang.isFreeTier
                        ? BantuColors.forestDeep
                        : BantuColors.sunsetOrange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${lang.region} • ${lang.provinces} • ${lang.speakersEstimate}',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            '“${lang.greetingSample}” → ${lang.greetingPt}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Ouvir saudação',
                visualDensity: VisualDensity.compact,
                onPressed: () => widget.controller.speakText(lang.greetingPt),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  size: 20,
                  color: BantuColors.emeraldVibrant,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  widget.controller.setSelectedLanguage(lang.code);
                  widget.controller.runTranslation(lang.quickExamples.first);
                  widget.controller.setTab(3);
                },
                icon: const Icon(Icons.north_east_rounded, size: 16),
                label: const Text('Traduzir'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: lang.corpusCoverage,
              minHeight: 5,
              backgroundColor: BantuColors.sandSurface,
              valueColor: const AlwaysStoppedAnimation<Color>(
                BantuColors.emeraldVibrant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessCard(bool isDark, BantuResponsive resp) {
    return Container(
      padding: EdgeInsets.all(resp.isCompact ? 18 : 24),
      decoration: BoxDecoration(
        gradient: BantuColors.deepGreenGradient,
        borderRadius: BorderRadius.circular(28),
        border: isDark
            ? Border.all(color: BantuColors.hcAccent, width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '02  /  ACESSO',
            style: TextStyle(
              color: BantuColors.goldBright,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Duas línguas gratuitas.\nOutras opções premium.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'O plano prevê acesso gratuito permanente a duas línguas moçambicanas (Xichangana e Emakhuwa) com áudio e Bíblia paralela. As restantes línguas expandem-se com apoio da comunidade e planos premium.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: const [
                Text(
                  'ACESSO GRATUITO',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  '02',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: const [
                Text(
                  'OUTRAS LÍNGUAS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  'Premium',
                  style: TextStyle(
                    color: BantuColors.goldBright,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(ThemeData theme, bool isDark, BantuResponsive resp) {
    return Container(
      padding: EdgeInsets.all(resp.isCompact ? 18 : 22),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '03  /  FALE CONNOSCO',
            style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.3),
          ),
          const SizedBox(height: 8),
          Text(
            'A sua língua importa.',
            style: theme.textTheme.displaySmall?.copyWith(
              fontSize: resp.isCompact ? 22 : 25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Partilhe uma ideia, um livro paralelo ou uma língua moçambicana que gostaria de ver incluída no BantuWorld.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _suggestionCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText:
                  'Ex: Gostaria de incluir Elomwe ou Ciyao com o livro dos Provérbios...',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitSuggestion,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Escrever ao BantuWorld'),
            ),
          ),
          if (widget.controller.communitySuggestions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'SUGESTÕES ENVIADAS (${widget.controller.communitySuggestions.length})',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            ...widget.controller.communitySuggestions.take(3).map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('• $s', style: theme.textTheme.bodyMedium),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final twoColBottom = resp.width >= 880;

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAccessibilityBanner(context, theme, isDark, resp),
            const SizedBox(height: 24),

            // 01 / A PROPOSTA
            Text(
              '01  /  A PROPOSTA',
              style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Da mensagem à compreensão, com menos distância.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Text(
                'Queremos que a comunicação entre línguas moçambicanas seja simples, inclusiva e culturalmente fiel — usando textos paralelos como a Bíblia e livros locais.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),

            if (resp.width >= 820)
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _EditorialStepCard(
                      number: '01',
                      title: 'Escolha a língua de origem',
                      description:
                          'Indique a língua moçambicana (Xichangana, Emakhuwa, Cisena, Cindau, Cinyanja e mais).',
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: _EditorialStepCard(
                      number: '02',
                      title: 'Escreva, fale ou compare na Bíblia',
                      description:
                          'Digite, grave áudio para transcrição ou compare directamente versículos da Bíblia em língua local e Portuguesa.',
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: _EditorialStepCard(
                      number: '03',
                      title: 'Escolha o destino e ouça em áudio',
                      description:
                          'Traduza para Português, Inglês ou ambos, com guia fonético e leitura em voz alta.',
                    ),
                  ),
                ],
              )
            else ...const [
              _EditorialStepRow(
                number: '01',
                title: 'Escolha a língua de origem',
                description:
                    'Indique a língua moçambicana (Xichangana, Emakhuwa, Cisena, Cindau, Cinyanja e mais).',
              ),
              Divider(height: 24),
              _EditorialStepRow(
                number: '02',
                title: 'Escreva, fale ou compare na Bíblia',
                description:
                    'Digite, grave áudio para transcrição ou compare directamente versículos da Bíblia em língua local e Portuguesa.',
              ),
              Divider(height: 24),
              _EditorialStepRow(
                number: '03',
                title: 'Escolha o destino e ouça em áudio',
                description:
                    'Traduza para Português, Inglês ou ambos, com guia fonético e leitura em voz alta.',
              ),
            ],
            const SizedBox(height: 26),

            // Languages Catalog Header
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'LÍNGUAS MOÇAMBICANAS (${MozambicanCorpus.languages.length})',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(letterSpacing: 1.2),
                ),
                Text(
                  'Meta: 20+ línguas',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BantuColors.sunsetOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Responsive 1 / 2 / 3-column Languages Grid (intrinsic height -> zero overflow at 150% text scale!)
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 12.0;
                final cols = resp.languageGridColumns;
                final itemWidth = cols == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: MozambicanCorpus.languages.map((lang) {
                    return SizedBox(
                      width: itemWidth,
                      child: _buildLanguageCard(theme, isDark, lang),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 22),

            // 02 / ACESSO + 03 / FALE CONNOSCO (side-by-side on wide viewports)
            if (twoColBottom)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildAccessCard(isDark, resp)),
                  const SizedBox(width: 20),
                  Expanded(child: _buildFeedbackCard(theme, isDark, resp)),
                ],
              )
            else ...[
              _buildAccessCard(isDark, resp),
              const SizedBox(height: 22),
              _buildFeedbackCard(theme, isDark, resp),
            ],
            const SizedBox(height: 26),

            // Official Brand Footer featuring the full BantuWorld Logo Image
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: BantuColors.borderSubtle),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/bantuworld_logo.jpg',
                      height: resp.isCompact ? 130 : 165,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const BantuLogoBadge(
                        size: 64,
                        showTagline: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Línguas moçambicanas, mais perto de todos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: BantuColors.forestDeep,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '© BantuWorld Moçambique • Tradução, Bíblia Paralela & Acessibilidade',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: BantuColors.inkSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialStepRow extends StatelessWidget {
  final String number;
  final String title;
  final String description;

  const _EditorialStepRow({
    required this.number,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: theme.textTheme.labelLarge?.copyWith(
            color: BantuColors.sunsetOrange,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(description, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorialStepCard extends StatelessWidget {
  final String number;
  final String title;
  final String description;

  const _EditorialStepCard({
    required this.number,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF395944) : BantuColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: theme.textTheme.labelLarge?.copyWith(
              color: BantuColors.sunsetOrange,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(description, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
