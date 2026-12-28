import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../Pags_Auth/auth_page.dart';
import '../Pags_Auth/auth_style.dart';
import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/ubs_avatar.dart';
import 'qr_code.dart';

class _PerfilColors {
  static const Color green = Color(0xFF2B5620);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color iconGreen = Color(0xFF4F7A46);
  static const Color cardSage = Color(0xFFAEC09E);
  static const Color cardSageBorder = Color(0xFF4E7A46);
  static const Color gold = Color(0xFFE4C327);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color circleCream = Color(0xFFF5EED6);
  static const Color textMuted = Color(0xFF5D6B57);
  static const Color availableBg = Color(0xFFD5E4CD);
  static const Color availableText = Color(0xFF2E6B27);
}

class _PerfilData {
  final int id;
  final String nome;
  final String bairro;
  final String endereco;
  final String telefone;
  final String horario;
  final String? imagemUrl;
  final bool ativa;

  const _PerfilData({
    required this.id,
    required this.nome,
    required this.bairro,
    required this.endereco,
    required this.telefone,
    required this.horario,
    required this.imagemUrl,
    required this.ativa,
  });

  factory _PerfilData.fromJson(Map<String, dynamic> json) {
    return _PerfilData(
      id: (json['id'] as num?)?.toInt() ?? 1,
      nome: json['nome']?.toString() ?? '',
      bairro: json['bairro']?.toString() ?? '',
      endereco: json['endereco']?.toString() ?? '',
      telefone: json['telefone']?.toString() ?? '',
      horario: json['horario_funcionamento']?.toString() ?? '',
      imagemUrl: json['imagem_url']?.toString(),
      ativa: json['ativa'] == 1 || json['ativa'] == true,
    );
  }
}

class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  _PerfilData? _dados;
  bool _loading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarPerfil();
  }

  Future<void> _carregarPerfil() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final json = await ApiService.getUbs(UbsSession.ubsId);
      if (!mounted) return;
      UbsSession.update(json);
      setState(() {
        _dados = _PerfilData.fromJson(json);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o perfil da UBS.';
        _loading = false;
      });
    }
  }

  Future<void> _abrirEdicao() async {
    if (_dados == null) return;
    final atualizado = await Navigator.of(context).push<_PerfilData>(
      MaterialPageRoute(
        builder: (_) => EditarPerfilPage(initialData: _dados!),
      ),
    );
    if (atualizado != null && mounted) {
      UbsSession.update({
        'nome': atualizado.nome,
        'bairro': atualizado.bairro,
        'endereco': atualizado.endereco,
        'telefone': atualizado.telefone,
        'horario_funcionamento': atualizado.horario,
        'imagem_url': atualizado.imagemUrl,
      });
      setState(() => _dados = atualizado);
    }
  }

  void _sair() {
    UbsSession.clear();
    Navigator.of(context).pushAndRemoveUntil(
      greenTransitionRoute(const AuthPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PerfilColors.cream,
      body: Column(
        children: [
          _PerfilHeader(
            imagemUrl: _dados?.imagemUrl,
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: _PerfilColors.darkGreen,
                    ),
                  )
                : _erro != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _erro!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _PerfilColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _carregarPerfil,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _PerfilColors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Tentar novamente'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _BadgeTitle(
                              iconAsset: 'lib/IMG/IncialPage_UBS/Vector-5.png',
                              title: 'Perfil',
                            ),
                            const SizedBox(height: 16),
                            _ResumoUnidadeCard(dados: _dados!),
                            const SizedBox(height: 16),
                            _InfoDetalheCard(
                              icon: Icons.location_on_outlined,
                              title: 'Endereço',
                              subtitle: _dados!.endereco,
                            ),
                            const SizedBox(height: 10),
                            _InfoDetalheCard(
                              icon: Icons.phone_outlined,
                              title: 'Telefone',
                              subtitle: _dados!.telefone,
                            ),
                            const SizedBox(height: 10),
                            _InfoDetalheCard(
                              icon: Icons.access_time,
                              title: 'Horário de funcionamento',
                              subtitle: _dados!.horario,
                            ),
                            const SizedBox(height: 22),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: _abrirEdicao,
                                icon: const Icon(Icons.edit, size: 17),
                                label: const Text(
                                  'Editar informações',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _PerfilColors.green,
                                  foregroundColor: Colors.white,
                                  elevation: 3,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const UbsQrPage(),
                                  ),
                                ),
                                icon: const Icon(Icons.qr_code_2, size: 18),
                                label: const Text(
                                  'QR Code da unidade',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _PerfilColors.iconGreen,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: TextButton.icon(
                                onPressed: _sair,
                                icon: const Icon(Icons.logout_rounded, size: 18),
                                label: const Text(
                                  'Sair da conta',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: _PerfilColors.darkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _PerfilBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _ResumoUnidadeCard extends StatelessWidget {
  const _ResumoUnidadeCard({required this.dados});

  final _PerfilData dados;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          UbsAvatarCircle(
            imageUrl: dados.imagemUrl,
            size: 72,
            backgroundColor: _PerfilColors.circleCream,
            placeholder: const Icon(
              Icons.image_outlined,
              size: 32,
              color: Color(0xFF7D7863),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dados.nome,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: _PerfilColors.darkGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _PerfilColors.availableBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircleAvatar(
                        radius: 3,
                        backgroundColor: _PerfilColors.availableText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        dados.ativa ? 'Unidade ativa' : 'Unidade inativa',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: _PerfilColors.availableText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                _IconLine(
                  icon: Icons.location_on_outlined,
                  text: dados.endereco,
                ),
                const SizedBox(height: 2),
                _IconLine(
                  icon: Icons.phone,
                  text: dados.telefone,
                ),
                const SizedBox(height: 2),
                _IconLine(
                  icon: Icons.access_time,
                  text: dados.horario,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12.5, color: _PerfilColors.darkGreen),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: _PerfilColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoDetalheCard extends StatelessWidget {
  const _InfoDetalheCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _PerfilColors.iconGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: _PerfilColors.darkGreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.25,
                    color: _PerfilColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TELA DE EDIÇÃO DO PERFIL
// -----------------------------------------------------------------------------
class EditarPerfilPage extends StatefulWidget {
  const EditarPerfilPage({super.key, required this.initialData});

  final _PerfilData initialData;

  @override
  State<EditarPerfilPage> createState() => _EditarPerfilPageState();
}

class _EditarPerfilPageState extends State<EditarPerfilPage> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nomeController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _enderecoController;
  late final TextEditingController _horarioController;
  String? _imagemUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.initialData.nome);
    _telefoneController =
        TextEditingController(text: widget.initialData.telefone);
    _enderecoController =
        TextEditingController(text: widget.initialData.endereco);
    _horarioController =
        TextEditingController(text: widget.initialData.horario);
    _imagemUrl = widget.initialData.imagemUrl;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _enderecoController.dispose();
    _horarioController.dispose();
    super.dispose();
  }

  Future<void> _selecionarImagemGaleria() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 75,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final mime = picked.mimeType ?? 'image/jpeg';
      if (!mounted) return;
      setState(() {
        _imagemUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível acessar a galeria.'),
          backgroundColor: _PerfilColors.darkGreen,
        ),
      );
    }
  }

  Future<void> _salvar() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final json = await ApiService.updateUbs(widget.initialData.id, {
        'nome': _nomeController.text.trim().isEmpty
            ? widget.initialData.nome
            : _nomeController.text.trim(),
        'telefone': _telefoneController.text.trim().isEmpty
            ? widget.initialData.telefone
            : _telefoneController.text.trim(),
        'endereco': _enderecoController.text.trim().isEmpty
            ? widget.initialData.endereco
            : _enderecoController.text.trim(),
        'horario_funcionamento': _horarioController.text.trim().isEmpty
            ? widget.initialData.horario
            : _horarioController.text.trim(),
        'imagem_url': _imagemUrl,
      });

      if (!mounted) return;
      Navigator.of(context).pop(_PerfilData.fromJson(json));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar alterações no servidor.'),
          backgroundColor: _PerfilColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PerfilColors.cream,
      body: Column(
        children: [
          _EditarWaveHeader(imagemUrl: _imagemUrl),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _BadgeTitle(
                    icon: Icons.edit,
                    title: 'Editar',
                  ),
                  const SizedBox(height: 14),
                  _AlterarImagemCard(
                    imagemUrl: _imagemUrl,
                    onTap: _selecionarImagemGaleria,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Informações da unidade',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _PerfilColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _EditFieldRow(
                    icon: Icons.person_outline,
                    label: 'Seu Nome',
                    hint: 'Inserir Nome',
                    controller: _nomeController,
                  ),
                  _EditFieldRow(
                    icon: Icons.phone,
                    label: 'Seu Telefone',
                    hint: 'Inserir Telefone',
                    controller: _telefoneController,
                  ),
                  _EditFieldRow(
                    icon: Icons.location_on_outlined,
                    label: 'Endereço',
                    hint: 'Inserir Endereço',
                    controller: _enderecoController,
                  ),
                  _EditFieldRow(
                    icon: Icons.access_time,
                    label: 'Horário de funcionamento',
                    hint: 'Inserir Horário de funcionamento',
                    controller: _horarioController,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _salvar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _PerfilColors.green,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Salvar informações',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: _PerfilColors.green,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.chevron_left,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _PerfilBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _AlterarImagemCard extends StatelessWidget {
  const _AlterarImagemCard({
    required this.imagemUrl,
    required this.onTap,
  });

  final String? imagemUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage =
        imagemUrl != null && imagemUrl!.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: _PerfilColors.cardSage,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _PerfilColors.cardSageBorder.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _PerfilColors.darkGreen.withValues(alpha: 0.65),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 10),
              if (hasImage)
                UbsAvatarCircle(
                  imageUrl: imagemUrl,
                  size: 52,
                  backgroundColor: _PerfilColors.circleCream,
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _PerfilColors.gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 26),
                ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  children: [
                    Text(
                      'Alterar a imagem da unidade',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _PerfilColors.darkGreen,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Toque para abrir a galeria\ne selecionar a imagem',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.25,
                        color: _PerfilColors.darkGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditFieldRow extends StatelessWidget {
  const _EditFieldRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.controller,
  });

  final IconData icon;
  final String label;
  final String hint;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: _PerfilColors.darkGreen, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _PerfilColors.darkGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: controller,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _PerfilColors.darkGreen,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFA09C8B),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// COMPONENTES COMPARTILHADOS
// -----------------------------------------------------------------------------
class _BadgeTitle extends StatelessWidget {
  const _BadgeTitle({
    this.icon,
    this.iconAsset,
    required this.title,
  });

  final IconData? icon;
  final String? iconAsset;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 28),
            padding: const EdgeInsets.fromLTRB(48, 5, 56, 5),
            decoration: BoxDecoration(
              color: _PerfilColors.green,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _PerfilColors.green,
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: iconAsset != null
                ? Image.asset(iconAsset!, fit: BoxFit.contain)
                : Icon(icon, color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }
}

class _PerfilHeader extends StatelessWidget {
  const _PerfilHeader({required this.imagemUrl});

  final String? imagemUrl;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final height = 128.0 + top;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _PerfilWavePainter()),
          ),
          Positioned(
            top: top + 18,
            left: 18,
            child: UbsHeaderAvatar(
              imageUrl: imagemUrl,
              size: 46,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditarWaveHeader extends StatelessWidget {
  const _EditarWaveHeader({this.imagemUrl});

  final String? imagemUrl;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final height = 104.0 + top;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _EditarWavePainter()),
          ),
          Positioned(
            top: top + 14,
            left: 18,
            child: UbsHeaderAvatar(
              imageUrl: imagemUrl,
              size: 42,
              backgroundColor: _PerfilColors.cream,
            ),
          ),
        ],
      ),
    );
  }
}

class _PerfilWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(0, size.height * 0.95)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.65,
        size.width * 0.42,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.80,
        size.width * 0.75,
        size.height * 0.98,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = _PerfilColors.green
        ..style = PaintingStyle.fill,
    );

    final borderPath = Path()
      ..moveTo(0, size.height * 0.95)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.65,
        size.width * 0.42,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.80,
        size.width * 0.75,
        size.height * 0.98,
        size.width,
        size.height * 0.86,
      );

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = const Color(0xFF5D8A4E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EditarWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(0, size.height * 0.85)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.58,
        size.width * 0.55,
        size.height * 0.45,
        size.width * 0.62,
        size.height * 0.78,
      )
      ..cubicTo(
        size.width * 0.68,
        size.height * 1.04,
        size.width * 0.85,
        size.height * 0.94,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = _PerfilColors.green
        ..style = PaintingStyle.fill,
    );

    final borderPath = Path()
      ..moveTo(0, size.height * 0.85)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.58,
        size.width * 0.55,
        size.height * 0.45,
        size.width * 0.62,
        size.height * 0.78,
      )
      ..cubicTo(
        size.width * 0.68,
        size.height * 1.04,
        size.width * 0.85,
        size.height * 0.94,
        size.width,
        size.height * 0.86,
      );

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = const Color(0xFF5D8A4E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PerfilBottomBar extends StatelessWidget {
  const _PerfilBottomBar({required this.onHomeTap});

  final VoidCallback onHomeTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 58 + bottomPadding,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 16 + bottomPadding,
              color: _PerfilColors.green,
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: _PerfilColors.green,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onHomeTap,
                child: Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  child: const Icon(Icons.home, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
