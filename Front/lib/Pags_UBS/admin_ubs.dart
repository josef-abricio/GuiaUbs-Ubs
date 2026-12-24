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
  bool _loading = true;
  String? _error;

  // Formulário de cadastro
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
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
    _carregarUbs();
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _bairroCtrl.dispose();
    _enderecoCtrl.dispose();
    _telefoneCtrl.dispose();
    _horarioCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _confirmarCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarUbs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ApiService.getAllUbs();
      if (!mounted) return;
      setState(() {
        _ubsList = list;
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
      await _carregarUbs();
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
      await _carregarUbs();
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
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: _buildAreaTabs(),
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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 14,
        16,
        18,
      ),
      decoration: const BoxDecoration(
        color: AuthColors.green,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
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
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Painel Administrativo • GuiaUBS',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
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
              label: 'UBS Cadastradas',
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
                onPressed: _carregarUbs,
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

    if (_ubsList.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma UBS cadastrada.',
          style: TextStyle(color: AuthColors.textMuted),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarUbs,
      color: AuthColors.green,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        itemCount: _ubsList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final ubs = _ubsList[index];
          final nivel = (ubs['nivel_permisão'] ?? 'ubs').toString();
          final isAdm = nivel.toLowerCase() == 'administrador';
          final isCurrent = (ubs['id'] as num?)?.toInt() == UbsSession.ubsId;

          return Container(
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
                            'Bairro: ${ubs['bairro'] ?? '—'}',
                            style: const TextStyle(
                              fontSize: 13,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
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
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isAdm
                              ? const Color(0xFF5A2D91)
                              : AuthColors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AuthColors.fieldBorder),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _alterarSenha(ubs),
                      icon: const Icon(Icons.key_rounded, size: 17),
                      label: const Text('Alterar senha'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AuthColors.darkGreen,
                        side: const BorderSide(color: AuthColors.fieldBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: isCurrent ? null : () => _apagarUbs(ubs),
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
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
          );
        },
      ),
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
                  DropdownMenuItem(value: 'ubs', child: Text('UBS (Padrão)')),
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
