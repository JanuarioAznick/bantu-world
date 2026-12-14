import 'package:flutter/material.dart';

import '../data/mozambican_corpus.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import 'bantu_logo.dart';
import 'responsive_layout.dart';

/// Fashionable User Registration, Login & Account Profile modal.
/// Adapts seamlessly as a bottom sheet on mobile and a centered dialog on tablet/desktop.
class UserAuthSheet extends StatefulWidget {
  final AppController controller;
  final bool startInRegisterMode;

  const UserAuthSheet({
    super.key,
    required this.controller,
    this.startInRegisterMode = true,
  });

  static void show(
    BuildContext context,
    AppController controller, {
    bool startInRegisterMode = true,
  }) {
    showResponsiveModal<void>(
      context: context,
      maxDialogWidth: 540,
      builder: (_) => UserAuthSheet(
        controller: controller,
        startInRegisterMode: startInRegisterMode,
      ),
    );
  }

  @override
  State<UserAuthSheet> createState() => _UserAuthSheetState();
}

class _UserAuthSheetState extends State<UserAuthSheet> {
  static const List<String> _provinces = [
    'Maputo Cidade',
    'Maputo Província',
    'Gaza',
    'Inhambane',
    'Sofala',
    'Manica',
    'Tete',
    'Zambézia',
    'Nampula',
    'Niassa',
    'Cabo Delgado',
  ];

  static const List<String> _roles = [
    'Estudante',
    'Tradutor / Investigador',
    'Igreja / Comunidade',
    'Visitante',
  ];

  late bool _isRegisterMode;
  bool _obscurePassword = true;
  bool _isEditingProfile = false;
  String? _errorMessage;

  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String _selectedProvince = 'Maputo Cidade';
  String _selectedLanguageCode = 'tso';
  String _selectedRole = 'Comunidade';

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.startInRegisterMode;
    _selectedLanguageCode = widget.controller.selectedLanguageCode;
    _selectedRole = _roles[2];
    _syncFromCurrentUser();
  }

  void _syncFromCurrentUser() {
    final user = widget.controller.currentUser;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _contactCtrl.text = user.emailOrPhone;
      _selectedProvince = _provinces.contains(user.province)
          ? user.province
          : _provinces.first;
      _selectedLanguageCode = user.preferredLanguageCode;
      _selectedRole = _roles.contains(user.role) ? user.role : _roles.first;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _handleAuthSubmit() {
    setState(() => _errorMessage = null);

    final String? error;
    if (_isRegisterMode) {
      error = widget.controller.registerUser(
        fullName: _nameCtrl.text,
        emailOrPhone: _contactCtrl.text,
        password: _passwordCtrl.text,
        province: _selectedProvince,
        preferredLanguageCode: _selectedLanguageCode,
        role: _selectedRole,
      );
    } else {
      error = widget.controller.loginUser(
        emailOrPhone: _contactCtrl.text,
        password: _passwordCtrl.text,
      );
    }

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    Navigator.of(context).pop();
    final name = widget.controller.currentUser?.fullName ?? '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BantuColors.forestDeep,
        content: Text(
          _isRegisterMode
              ? 'Bem-vindo ao BantuWorld, $name! Conta criada com sucesso.'
              : 'Sessão iniciada com sucesso. Olá, $name!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final resp = BantuResponsive.of(context);
        final user = widget.controller.currentUser;

        return Padding(
          padding: EdgeInsets.only(
            bottom: resp.isWide ? 0 : MediaQuery.of(context).viewInsets.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: resp.height * 0.90),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: resp.isWide
                    ? BorderRadius.circular(28)
                    : const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(
                  color:
                      isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                resp.isCompact ? 16 : 22,
                16,
                resp.isCompact ? 16 : 22,
                24,
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: user != null
                      ? _buildProfileView(context, theme, isDark, resp)
                      : _buildAuthFormView(context, theme, isDark, resp),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthFormView(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!resp.isWide)
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        Row(
          children: [
            const Expanded(
              child: BantuLogoBadge(
                size: 40,
                showWordmark: true,
                showTagline: true,
              ),
            ),
            IconButton(
              tooltip: 'Fechar',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          _isRegisterMode
              ? 'Criar conta no BantuWorld'
              : 'Entrar na sua conta',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          _isRegisterMode
              ? 'Guarde os seus padrões de voz, palavras favoritas, versículos e contribuições linguísticas.'
              : 'Aceda ao seu perfil, dicionário pessoal e padrões treinados.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),

        // Fashionable Mode Switcher Pill
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0C1C13) : BantuColors.sandSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: _AuthTabPill(
                  label: 'Criar Conta',
                  selected: _isRegisterMode,
                  onTap: () => setState(() {
                    _isRegisterMode = true;
                    _errorMessage = null;
                  }),
                ),
              ),
              Expanded(
                child: _AuthTabPill(
                  label: 'Entrar',
                  selected: !_isRegisterMode,
                  onTap: () => setState(() {
                    _isRegisterMode = false;
                    _errorMessage = null;
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: BantuColors.flameRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: BantuColors.flameRed.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: BantuColors.flameRed,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: BantuColors.flameRed,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_isRegisterMode) ...[
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nome Completo *',
              hintText: 'Ex: Januário Mabjaia',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
        ],

        TextField(
          controller: _contactCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email ou Telefone (+258) *',
            hintText: 'Ex: nome@bantuworld.mz ou 84 123 4567',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            labelText: 'Palavra-passe *',
            hintText: 'Mínimo 4 caracteres',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),

        if (_isRegisterMode) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedProvince,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Província de Moçambique',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: _provinces
                .map(
                  (p) => DropdownMenuItem(
                    value: p,
                    child: Text(p, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedProvince = v);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedLanguageCode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Língua Moçambicana Preferida',
              prefixIcon: Icon(Icons.translate_rounded),
            ),
            items: MozambicanCorpus.languages
                .map(
                  (l) => DropdownMenuItem(
                    value: l.code,
                    child: Text(
                      '${l.name} (${l.region})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedLanguageCode = v);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedRole,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Perfil de Utilizador',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: _roles
                .map(
                  (r) => DropdownMenuItem(
                    value: r,
                    child: Text(r, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedRole = v);
            },
          ),
        ],

        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _handleAuthSubmit,
            icon: Icon(
              _isRegisterMode
                  ? Icons.person_add_alt_1_rounded
                  : Icons.login_rounded,
            ),
            label: Text(
              _isRegisterMode ? 'Concluir Cadastro' : 'Entrar no BantuWorld',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continuar como convidado por agora'),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileView(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    final user = widget.controller.currentUser!;
    final lang = MozambicanCorpus.byCode(user.preferredLanguageCode);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!resp.isWide)
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: BantuColors.brandGradient,
              ),
              alignment: Alignment.center,
              child: Text(
                user.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: theme.textTheme.titleLarge),
                  Text(
                    '${user.role} • ${user.province}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    '${user.emailOrPhone} • ${lang.name}',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Fechar',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Personal contribution metrics
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ProfileMetricChip(
              icon: Icons.school_rounded,
              color: BantuColors.servicesPurple,
              label: '${widget.controller.trainedPatterns.length} padrões voz',
            ),
            _ProfileMetricChip(
              icon: Icons.favorite_rounded,
              color: BantuColors.sunsetOrange,
              label:
                  '${widget.controller.favoriteWordKeys.length} palavras fav.',
            ),
            _ProfileMetricChip(
              icon: Icons.translate_rounded,
              color: BantuColors.translatorBlue,
              label: '${widget.controller.history.length} traduções',
            ),
          ],
        ),
        const Divider(height: 28),

        if (_isEditingProfile) ...[
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nome Completo'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedProvince,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Província'),
            items: _provinces
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedProvince = v);
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedLanguageCode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Língua Preferida'),
            items: MozambicanCorpus.languages
                .map(
                  (l) => DropdownMenuItem(
                    value: l.code,
                    child: Text('${l.name} (${l.region})'),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedLanguageCode = v);
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedRole,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Perfil'),
            items: _roles
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedRole = v);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _isEditingProfile = false),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    widget.controller.updateCurrentUserProfile(
                      fullName: _nameCtrl.text,
                      province: _selectedProvince,
                      preferredLanguageCode: _selectedLanguageCode,
                      role: _selectedRole,
                    );
                    setState(() => _isEditingProfile = false);
                  },
                  child: const Text('Guardar'),
                ),
              ),
            ],
          ),
        ] else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  _syncFromCurrentUser();
                  setState(() => _isEditingProfile = true);
                },
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar Perfil'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  widget.controller.logoutUser();
                  Navigator.of(context).pop();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: BantuColors.flameRed,
                  side: BorderSide(
                    color: BantuColors.flameRed.withValues(alpha: 0.45),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Terminar Sessão'),
              ),
            ],
          ),
      ],
    );
  }
}

class _AuthTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AuthTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? BantuColors.forestDeep : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: selected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _ProfileMetricChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _ProfileMetricChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
