import 'package:flutter/material.dart';

import '../Pags_Auth/auth_page.dart';
import '../Pags_Auth/auth_style.dart';
import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/confirm_delete_dialog.dart';

class AdminUbsPage extends StatefulWidget {
  const AdminUbsPage({super.key});

  @override
  State<AdminUbsPage> createState() => _AdminUbsPageState();
}

class _AdminUbsPageState extends State<AdminUbsPage> {
  int _areaIndex = 0; // 0 = UBS Cadastradas, 1 = Cadastrar UBS
  List<Map<String, dynamic>> _ubsList = [];
  Map<String, dynamic>? _resumo;
  bool _loading = true;
  String? _error;

  // Busca e filtro de acessos
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _filter = 'todas'; // todas | ubs | admins | ativas | inativas

  // Formulário de cadastro
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _responsavelCtrl = TextEditingController();
  final _bairroCtrl = TextEditingController();
  final _enderecoCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _horarioCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _confirmarCtrl = TextEditingController();
  String _nivelSelecionado = 'ubs';
  bool _saving = false;
  bool _senhaVisivel = false;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nomeCtrl.dispose();
    _responsavelCtrl.dispose();
    _bairroCtrl.dispose();
    _enderecoCtrl.dispose();
    _telefoneCtrl.dispose();
    _horarioCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _confirmarCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        ApiService.getAllUbs(),
        ApiService.getAdminResumo().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final list = results[0] as List<Map<String, dynamic>>;
      final resumo = results[1] as Map<String, dynamic>;
      setState(() {
        _ubsList = list;
        _resumo = resumo.isEmpty ? null : resumo;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AuthColors.errorText : AuthColors.green,
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredList {
    final q = _searchQuery.trim().toLowerCase();
    return _ubsList.where((item) {
      final nivel = (item['nivel_permisão'] ?? 'ubs').toString().toLowerCase();
      final ativa = item['ativa'] == 1 || item['ativa'] == true;
      if (_filter == 'ubs' && nivel == 'administrador') return false;
      if (_filter == 'admins' && nivel != 'administrador') return false;
      if (_filter == 'ativas' && !ativa) return false;
      if (_filter == 'inativas' && ativa) return false;
      if (q.isEmpty) return true;
      return (item['nome'] ?? '').toString().toLowerCase().contains(q) ||
          (item['responsavel'] ?? '').toString().toLowerCase().contains(q) ||
          (item['bairro'] ?? '').toString().toLowerCase().contains(q) ||
          (item['email'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _editarUbs(Map<String, dynamic> ubs) async {
    final id = (ubs['id'] as num).toInt();
    final isCurrent = id == UbsSession.ubsId;

    final formKey = GlobalKey<FormState>();
    final nomeCtrl = TextEditingController(text: ubs['nome']?.toString() ?? '');
    final respCtrl = TextEditingController(
      text: ubs['responsavel']?.toString() ?? '',
    );
    final bairroCtrl = TextEditingController(
      text: ubs['bairro']?.toString() ?? '',
    );
    final endCtrl = TextEditingController(
      text: ubs['endereco']?.toString() ?? '',
    );
    final telCtrl = TextEditingController(
      text: ubs['telefone']?.toString() ?? '',
    );
    final horCtrl = TextEditingController(
      text: ubs['horario_funcionamento']?.toString() ?? '',
    );
    final emailCtrl = TextEditingController(
      text: ubs['email']?.toString() ?? '',
    );
    String nivel = (ubs['nivel_permisão'] ?? 'ubs').toString().toLowerCase() ==
            'administrador'
        ? 'administrador'
        : 'ubs';
    bool ativa = ubs['ativa'] == 1 || ubs['ativa'] == true;
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AuthColors.cream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Editar — ${ubs['nome'] ?? 'UBS'}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.darkGreen,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nomeCtrl,
                          decoration: _inputDecoration('Nome da UBS'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o nome.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: respCtrl,
                          decoration: _inputDecoration('Responsável / Gerente'),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: bairroCtrl,
                          decoration: _inputDecoration('Bairro'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o bairro.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: endCtrl,
                          decoration: _inputDecoration('Endereço'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o endereço.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: telCtrl,
                          decoration: _inputDecoration('Telefone'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o telefone.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: horCtrl,
                          decoration: _inputDecoration('Horário de funcionamento'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o horário.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _inputDecoration('E-mail de acesso'),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: nivel,
                          decoration: _inputDecoration('Nível de permissão'),
                          items: const [
                            DropdownMenuItem(
                              value: 'ubs',
                              child: Text('UBS (Gerente)'),
                            ),
                            DropdownMenuItem(
                              value: 'administrador',
                              child: Text('Administrador'),
                            ),
                          ],
                          onChanged: isCurrent
                              ? null
                              : (val) {
                                  if (val != null) {
                                    setDialogState(() => nivel = val);
                                  }
                                },
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Unidade ativa no sistema',
                            style: TextStyle(fontSize: 13.5),
                          ),
                          activeThumbColor: AuthColors.green,
                          value: ativa,
                          onChanged: isCurrent
                              ? null
                              : (val) => setDialogState(() => ativa = val),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setDialogState(() => busy = true);
                          try {
                            await ApiService.updateUbs(id, {
                              'nome': nomeCtrl.text.trim(),
                              'responsavel': respCtrl.text.trim().isEmpty
                                  ? null
                                  : respCtrl.text.trim(),
                              'bairro': bairroCtrl.text.trim(),
                              'endereco': endCtrl.text.trim(),
                              'telefone': telCtrl.text.trim(),
                              'horario_funcionamento': horCtrl.text.trim(),
                              'email': emailCtrl.text.trim().isEmpty
                                  ? null
                                  : emailCtrl.text.trim(),
                              'nivel_permisão': nivel,
                              'ativa': ativa ? 1 : 0,
                            });
                            if (!dialogCtx.mounted) return;
                            Navigator.of(dialogCtx).pop();
                            _showMessage('Unidade atualizada com sucesso!');
                            await _carregarDados();
                          } catch (e) {
                            setDialogState(() => busy = false);
                            _showMessage(
                              e.toString().replaceFirst('Exception: ', ''),
                              isError: true,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AuthColors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );

    nomeCtrl.dispose();
    respCtrl.dispose();
    bairroCtrl.dispose();
    endCtrl.dispose();
    telCtrl.dispose();
    horCtrl.dispose();
    emailCtrl.dispose();
  }

  Future<void> _alternarAtiva(Map<String, dynamic> ubs) async {
    final id = (ubs['id'] as num).toInt();
    if (id == UbsSession.ubsId) {
      _showMessage(
        'Não é possível desativar sua própria conta de administrador.',
        isError: true,
      );
      return;
    }
    final ativaAtual = ubs['ativa'] == 1 || ubs['ativa'] == true;
    final novaAtiva = ativaAtual ? 0 : 1;
    try {
      await ApiService.updateUbs(id, {'ativa': novaAtiva});
      _showMessage(
        novaAtiva == 1 ? 'Acesso ativado.' : 'Acesso desativado.',
      );
      await _carregarDados();
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  Future<void> _alterarSenha(Map<String, dynamic> ubs) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AuthColors.cream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Alterar senha — ${ubs['nome'] ?? 'UBS'}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.darkGreen,
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: _inputDecoration('Nova senha (mín. 6 caracteres)'),
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return 'Mínimo de 6 caracteres.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmCtrl,
                      obscureText: true,
                      decoration: _inputDecoration('Confirmar nova senha'),
                      validator: (v) {
                        if (v != passCtrl.text) {
                          return 'As senhas não coincidem.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setDialogState(() => busy = true);
                          try {
                            await ApiService.updateUbsPassword(
                              (ubs['id'] as num).toInt(),
                              passCtrl.text,
                            );
                            if (!dialogCtx.mounted) return;
                            Navigator.of(dialogCtx).pop();
                            _showMessage('Senha atualizada com sucesso!');
                          } catch (e) {
                            setDialogState(() => busy = false);
                            _showMessage(
                              e.toString().replaceFirst('Exception: ', ''),
                              isError: true,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AuthColors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );

    passCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _apagarUbs(Map<String, dynamic> ubs) async {
    final id = (ubs['id'] as num).toInt();
    if (id == UbsSession.ubsId) {
      _showMessage(
        'Não é possível apagar o administrador logado.',
        isError: true,
      );
      return;
    }

    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Apagar UBS',
      message:
          'Deseja realmente apagar "${ubs['nome'] ?? 'esta UBS'}" do sistema? Essa ação não pode ser desfeita.',
    );
    if (!confirmed) return;

    try {
      await ApiService.deleteUbs(id);
      _showMessage('UBS removida do sistema.');
      await _carregarDados();
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  Future<void> _cadastrarUbs() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      await ApiService.createUbs({
        'nome': _nomeCtrl.text.trim(),
        'responsavel': _responsavelCtrl.text.trim().isEmpty
            ? null
            : _responsavelCtrl.text.trim(),
        'bairro': _bairroCtrl.text.trim(),
        'endereco': _enderecoCtrl.text.trim(),
        'telefone': _telefoneCtrl.text.trim(),
        'horario_funcionamento': _horarioCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'senha': _senhaCtrl.text,
        'nivel_permisão': _nivelSelecionado,
        'ativa': 1,
      });

      _nomeCtrl.clear();
      _responsavelCtrl.clear();
      _bairroCtrl.clear();
      _enderecoCtrl.clear();
      _telefoneCtrl.clear();
      _horarioCtrl.clear();
      _emailCtrl.clear();
      _senhaCtrl.clear();
      _confirmarCtrl.clear();
      setState(() {
        _nivelSelecionado = 'ubs';
        _areaIndex = 0;
      });
      _showMessage('UBS cadastrada com sucesso!');
      await _carregarDados();
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _sair() {
    UbsSession.clear();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.cream,
      body: Column(
        children: [
          _buildHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
            child: _buildAreaTabs(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
            child: _buildResumoStrip(),
          ),
          Expanded(
            child: _areaIndex == 0
                ? _buildUbsCadastradasArea()
                : _buildCadastrarUbsArea(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final nomeAdmin = UbsSession.current?['nome']?.toString() ?? 'Administrador';
    final top = MediaQuery.of(context).padding.top;
    final height = 104.0 + top;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _AdminHeaderWavePainter(),
            ),
          ),
          Positioned(
            top: top + 14,
            left: 18,
            right: 12,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AuthColors.green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nomeAdmin,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Text(
                        'Painel Administrativo • GuiaUBS',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _sair,
                  tooltip: 'Sair',
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAreaTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AuthColors.fieldBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tabBtn(
              label: 'UBS Cadastradas (${_ubsList.length})',
              selected: _areaIndex == 0,
              onTap: () => setState(() => _areaIndex = 0),
            ),
          ),
          Expanded(
            child: _tabBtn(
              label: 'Cadastrar UBS',
              selected: _areaIndex == 1,
              onTap: () => setState(() => _areaIndex = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumoStrip() {
    final ativas = _ubsList
        .where((u) => u['ativa'] == 1 || u['ativa'] == true)
        .length;
    final totalRegs = _resumo == null
        ? 0
        : ((_resumo!['total_campanhas'] as num?)?.toInt() ?? 0) +
            ((_resumo!['total_vacinas'] as num?)?.toInt() ?? 0) +
            ((_resumo!['total_medicamentos'] as num?)?.toInt() ?? 0) +
            ((_resumo!['total_atendimentos'] as num?)?.toInt() ?? 0);

    return Row(
      children: [
        Expanded(
          child: _summaryTile(
            title: '${_ubsList.length} UBS',
            sub: '$ativas ativas',
            color: const Color(0xFFE6F2E9),
            textColor: AuthColors.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryTile(
            title: '$totalRegs registros',
            sub: 'Camp., vac., med.',
            color: const Color(0xFFFAEAE0),
            textColor: const Color(0xFFB84300),
          ),
        ),
      ],
    );
  }

  Widget _summaryTile({
    required String title,
    required String sub,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AuthColors.fieldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          Text(
            sub,
            style: const TextStyle(fontSize: 11.5, color: AuthColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AuthColors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AuthColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildUbsCadastradasArea() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AuthColors.green),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AuthColors.errorText),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _carregarDados,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AuthColors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final items = _filteredList;

    return RefreshIndicator(
      onRefresh: _carregarDados,
      color: AuthColors.green,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: _inputDecoration('Buscar por unidade, responsável ou e-mail...').copyWith(
              prefixIcon: const Icon(Icons.search, color: AuthColors.iconGreen),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('todas', 'Todas'),
                const SizedBox(width: 6),
                _filterChip('ubs', 'Gerentes / UBS'),
                const SizedBox(width: 6),
                _filterChip('admins', 'Administradores'),
                const SizedBox(width: 6),
                _filterChip('ativas', 'Ativas'),
                const SizedBox(width: 6),
                _filterChip('inativas', 'Inativas'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Nenhuma UBS encontrada para os filtros.',
                  style: TextStyle(color: AuthColors.textMuted),
                ),
              ),
            )
          else
            ...items.map((ubs) {
              final nivel = (ubs['nivel_permisão'] ?? 'ubs').toString();
              final isAdm = nivel.toLowerCase() == 'administrador';
              final isAtiva = ubs['ativa'] == 1 || ubs['ativa'] == true;
              final isCurrent =
                  (ubs['id'] as num?)?.toInt() == UbsSession.ubsId;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AuthColors.fieldBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ubs['nome']?.toString() ?? 'Sem nome',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AuthColors.darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Responsável: ${ubs['responsavel'] ?? 'Não definido'}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AuthColors.darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bairro: ${ubs['bairro'] ?? '—'}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AuthColors.textMuted,
                                  ),
                                ),
                                if (ubs['email'] != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    ubs['email'].toString(),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AuthColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isAdm
                                      ? const Color(0xFFECE5F7)
                                      : const Color(0xFFE6F2E9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  nivel,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isAdm
                                        ? const Color(0xFF5A2D91)
                                        : AuthColors.green,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isAtiva
                                      ? const Color(0xFFE6F2E9)
                                      : const Color(0xFFECEEE9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAtiva ? 'Ativa' : 'Inativa',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isAtiva
                                        ? AuthColors.green
                                        : AuthColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AuthColors.fieldBorder),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _editarUbs(ubs),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Editar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AuthColors.darkGreen,
                              side: const BorderSide(
                                color: AuthColors.fieldBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _alterarSenha(ubs),
                            icon: const Icon(Icons.key_rounded, size: 16),
                            label: const Text('Senha'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AuthColors.darkGreen,
                              side: const BorderSide(
                                color: AuthColors.fieldBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                isCurrent ? null : () => _alternarAtiva(ubs),
                            icon: const Icon(
                              Icons.power_settings_new_rounded,
                              size: 16,
                            ),
                            label: Text(isAtiva ? 'Desativar' : 'Ativar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AuthColors.darkGreen,
                              side: const BorderSide(
                                color: AuthColors.fieldBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed:
                                isCurrent ? null : () => _apagarUbs(ubs),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                            ),
                            label: const Text('Apagar'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFDEAEA),
                              foregroundColor: const Color(0xFFC62828),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final selected = _filter == id;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = id),
      selectedColor: AuthColors.green,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AuthColors.darkGreen,
      ),
      side: const BorderSide(color: AuthColors.fieldBorder),
    );
  }

  Widget _buildCadastrarUbsArea() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AuthColors.fieldBorder),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Cadastrar nova UBS',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.darkGreen,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nomeCtrl,
                decoration: _inputDecoration('Nome da UBS'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o nome.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _responsavelCtrl,
                decoration: _inputDecoration('Responsável / Gerente'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bairroCtrl,
                decoration: _inputDecoration('Bairro'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o bairro.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _enderecoCtrl,
                decoration: _inputDecoration('Endereço completo'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o endereço.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefoneCtrl,
                decoration: _inputDecoration('Telefone'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o telefone.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _horarioCtrl,
                decoration: _inputDecoration('Horário de funcionamento'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe o horário.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration('E-mail de acesso'),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isEmpty || !text.contains('@')) {
                    return 'Informe um e-mail válido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _nivelSelecionado,
                decoration: _inputDecoration('Nível de permissão'),
                items: const [
                  DropdownMenuItem(value: 'ubs', child: Text('UBS (Gerente)')),
                  DropdownMenuItem(
                    value: 'administrador',
                    child: Text('Administrador'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _nivelSelecionado = val);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _senhaCtrl,
                obscureText: !_senhaVisivel,
                decoration: _inputDecoration('Senha (mín. 6 caracteres)').copyWith(
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _senhaVisivel = !_senhaVisivel),
                    icon: Icon(
                      _senhaVisivel
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Mínimo de 6 caracteres.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmarCtrl,
                obscureText: !_senhaVisivel,
                decoration: _inputDecoration('Confirmar senha'),
                validator: (v) =>
                    (v != _senhaCtrl.text) ? 'As senhas não coincidem.' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _cadastrarUbs,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AuthColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Cadastrar UBS',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AuthColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AuthColors.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AuthColors.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AuthColors.green, width: 1.4),
      ),
    );
  }
}

class _AdminHeaderWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()
      ..lineTo(0, size.height * 0.90)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.84,
        size.width * 0.48,
        size.height * 0.97,
        size.width * 0.75,
        size.height * 0.92,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.89,
        size.width,
        size.height * 0.93,
      )
      ..lineTo(size.width, 0)
      ..close();

    final fillPaint = Paint()
      ..color = AuthColors.green
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final waveBorderPath = Path()
      ..moveTo(0, size.height * 0.90)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.84,
        size.width * 0.48,
        size.height * 0.97,
        size.width * 0.75,
        size.height * 0.92,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.89,
        size.width,
        size.height * 0.93,
      );

    final borderPaint = Paint()
      ..color = const Color(0xFF5D8A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawPath(waveBorderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
