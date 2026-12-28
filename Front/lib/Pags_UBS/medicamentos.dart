import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/ubs_avatar.dart';

const String _defaultCafUrl = 'https://consultacaf.saude.gov.br';

class _MedColors {
  static const Color green = Color(0xFF2B5620);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color iconGreen = Color(0xFF4F7A46);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color infoGreen = Color(0xFFD1E0C4);
  static const Color dialogCream = Color(0xFFF5EED6);
  static const Color gold = Color(0xFFE0C15A);
  static const Color textMuted = Color(0xFF5D6B57);
  static const Color hintGrey = Color(0xFF8E9489);
}

class _MedicamentoItem {
  final int id;
  final String nomeComercial;
  final String status;
  final String principioAtivo;
  final String dosagem;
  final String viaAdministracao;
  final String registroAnvisa;
  final String fabricante;
  final String loteValidade;
  final String disponibilidadeLocal;
  final String cafUrl;

  const _MedicamentoItem({
    required this.id,
    required this.nomeComercial,
    required this.status,
    required this.principioAtivo,
    this.dosagem = '',
    required this.viaAdministracao,
    required this.registroAnvisa,
    required this.fabricante,
    required this.loteValidade,
    this.disponibilidadeLocal = 'ubs',
    this.cafUrl = _defaultCafUrl,
  });

  bool get isExclusivoCaf => disponibilidadeLocal.toLowerCase() == 'caf';

  factory _MedicamentoItem.fromJson(Map<String, dynamic> json) {
    final caf = json['caf_url']?.toString().trim() ?? '';
    return _MedicamentoItem(
      id: (json['id'] as num).toInt(),
      nomeComercial: json['nome_comercial']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Disponível',
      principioAtivo: json['principio_ativo']?.toString() ?? '',
      dosagem: json['dosagem']?.toString() ?? '',
      viaAdministracao: json['via_administracao']?.toString() ?? '',
      registroAnvisa: json['registro_anvisa']?.toString() ?? '',
      fabricante: json['fabricante']?.toString() ?? '',
      loteValidade: json['lote_validade']?.toString() ?? '',
      disponibilidadeLocal:
          json['disponibilidade_local']?.toString() ?? 'ubs',
      cafUrl: caf.isEmpty ? _defaultCafUrl : caf,
    );
  }
}

class MedicamentosPage extends StatefulWidget {
  const MedicamentosPage({super.key});

  @override
  State<MedicamentosPage> createState() => _MedicamentosPageState();
}

class _MedicamentosPageState extends State<MedicamentosPage> {
  bool _infoExpanded = false;
  bool _loading = true;
  String? _erro;
  List<_MedicamentoItem> _medicamentos = [];

  @override
  void initState() {
    super.initState();
    _carregarMedicamentos();
  }

  Future<void> _carregarMedicamentos() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final lista = await ApiService.getMedicamentos(ubsId: UbsSession.ubsId);
      if (!mounted) return;
      setState(() {
        _medicamentos =
            lista.map((e) => _MedicamentoItem.fromJson(e)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os medicamentos.';
        _loading = false;
      });
    }
  }

  Future<void> _abrirCadastro() async {
    final novo = await Navigator.of(context).push<_MedicamentoItem>(
      MaterialPageRoute(builder: (_) => const CadastroMedicamentoPage()),
    );
    if (novo != null && mounted) {
      setState(() {
        _medicamentos.insert(0, novo);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _MedColors.cream,
      body: Column(
        children: [
          const _MedWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _MedicamentosBadgeHeader(),
                  const SizedBox(height: 18),
                  _AdicionarMedicamentoButton(onPressed: _abrirCadastro),
                  const SizedBox(height: 18),
                  _InformacoesImportantesCard(
                    expanded: _infoExpanded,
                    onToggle: () =>
                        setState(() => _infoExpanded = !_infoExpanded),
                  ),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _MedColors.darkGreen,
                        ),
                      ),
                    )
                  else if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        children: [
                          Text(
                            _erro!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _MedColors.textMuted),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _carregarMedicamentos,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _MedColors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  else if (_medicamentos.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Medicamentos cadastrados',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _MedColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _medicamentos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _MedicamentoCard(item: _medicamentos[index]),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const _FooterInfoCard(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _MedBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _MedicamentosBadgeHeader extends StatelessWidget {
  const _MedicamentosBadgeHeader();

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
            padding: const EdgeInsets.fromLTRB(28, 6, 20, 6),
            decoration: BoxDecoration(
              color: _MedColors.green,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Medicamentos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _MedColors.green,
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Image.asset(
              'lib/IMG/IncialPage_UBS/Vector-4.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdicionarMedicamentoButton extends StatelessWidget {
  const _AdicionarMedicamentoButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: _MedColors.green,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Adicionar\nmedicamento',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InformacoesImportantesCard extends StatelessWidget {
  const _InformacoesImportantesCard({
    required this.expanded,
    required this.onToggle,
  });

  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: _MedColors.darkGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Informações importantes',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _MedColors.darkGreen,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: _MedColors.darkGreen,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(
                height: 1,
                color: _MedColors.darkGreen.withValues(alpha: 0.25),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dados Básicos do Produto',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _MedColors.darkGreen,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  SizedBox(height: 6),
                  _BulletText(
                    'Nome comercial: O nome da marca do remédio.',
                  ),
                  _BulletText(
                    'Princípio ativo: O nome da substância que cura ou trata.',
                  ),
                  _BulletText(
                    'Concentração: A força ou dose (ex: 500 mg).',
                  ),
                  _BulletText(
                    'Forma farmacêutica: O formato do remédio (ex: comprimido, xarope).',
                  ),
                  _BulletText(
                    'Via de administração: Como usar (ex: oral, tópico).',
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Dados de Identificação e Controle',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _MedColors.darkGreen,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  SizedBox(height: 6),
                  _BulletText(
                    'Fabricante: O nome do laboratório que produz.',
                  ),
                  _BulletText(
                    'Registro na Anvisa: O número oficial de controle no Brasil.',
                  ),
                  _BulletText(
                    'Código de barras: O código EAN/GTIN da embalagem.',
                  ),
                  _BulletText(
                    'Lote e validade: O número do grupo de fabricação e o prazo final de uso.',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  const _BulletText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3, left: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: _MedColors.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11,
                height: 1.35,
                color: _MedColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicamentoCard extends StatelessWidget {
  const _MedicamentoCard({required this.item});

  final _MedicamentoItem item;

  @override
  Widget build(BuildContext context) {
    final disponivel = !item.status.toLowerCase().contains('indispon');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _MedColors.iconGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Image.asset(
              'lib/IMG/IncialPage_UBS/Vector-4.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nomeComercial,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _MedColors.darkGreen,
                  ),
                ),
                if (item.principioAtivo.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Princípio ativo: ${item.principioAtivo}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: _MedColors.textMuted,
                    ),
                  ),
                ],
                if (item.dosagem.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Dosagem: ${item.dosagem}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: _MedColors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.isExclusivoCaf
                            ? const Color(0xFFE2EEFB)
                            : const Color(0xFFE6F2E9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.isExclusivoCaf
                            ? 'Exclusivo na CAF'
                            : 'Disponível nesta UBS',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: item.isExclusivoCaf
                              ? const Color(0xFF1565B8)
                              : _MedColors.darkGreen,
                        ),
                      ),
                    ),
                    if (item.isExclusivoCaf)
                      InkWell(
                        onTap: () async {
                          final uri = Uri.tryParse(item.cafUrl);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.open_in_new,
                              size: 13,
                              color: Color(0xFF1565B8),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Consultar na CAF',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1565B8),
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (item.status.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: disponivel
                    ? _MedColors.infoGreen
                    : const Color(0xFFF3D6D6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.status,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: disponivel
                      ? _MedColors.darkGreen
                      : const Color(0xFF8B2E2E),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FooterInfoCard extends StatelessWidget {
  const _FooterInfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: _MedColors.infoGreen,
        borderRadius: BorderRadius.circular(14),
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
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: _MedColors.cream,
            ),
            child: const Icon(
              Icons.favorite_border,
              color: _MedColors.darkGreen,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Acompanhe os serviços e novidades da sua UBS.\n'
              'Consulte atendimentos, vacinas e medicamentos. '
              'Em caso de dúvidas, procure a unidade\u{1F49A}',
              style: TextStyle(
                fontSize: 11,
                height: 1.3,
                color: _MedColors.darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TELA DE CADASTRO DE MEDICAMENTO
// -----------------------------------------------------------------------------
class CadastroMedicamentoPage extends StatefulWidget {
  const CadastroMedicamentoPage({super.key});

  @override
  State<CadastroMedicamentoPage> createState() =>
      _CadastroMedicamentoPageState();
}

class _CadastroMedicamentoPageState extends State<CadastroMedicamentoPage> {
  final _nomeController = TextEditingController();
  final _statusController = TextEditingController();
  final _principioController = TextEditingController();
  final _dosagemController = TextEditingController();
  final _viaController = TextEditingController();
  final _cafUrlController = TextEditingController(text: _defaultCafUrl);
  String _disponibilidadeLocal = 'ubs';
  bool _saving = false;

  @override
  void dispose() {
    _nomeController.dispose();
    _statusController.dispose();
    _principioController.dispose();
    _dosagemController.dispose();
    _viaController.dispose();
    _cafUrlController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_saving) return;
    final nome = _nomeController.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o nome comercial do produto.'),
          backgroundColor: _MedColors.darkGreen,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final saved = await ApiService.createMedicamento({
        'ubs_id': UbsSession.ubsId,
        'nome_comercial': nome,
        'status': _statusController.text.trim().isEmpty
            ? 'Disponível'
            : _statusController.text.trim(),
        'principio_ativo': _principioController.text.trim(),
        'dosagem': _dosagemController.text.trim(),
        'via_administracao': _viaController.text.trim(),
        'disponibilidade_local': _disponibilidadeLocal,
        'caf_url': _disponibilidadeLocal == 'caf'
            ? (_cafUrlController.text.trim().isEmpty
                ? _defaultCafUrl
                : _cafUrlController.text.trim())
            : null,
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.72),
        builder: (dialogContext) {
          Future.delayed(const Duration(milliseconds: 2000), () {
            if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
              Navigator.of(dialogContext).pop();
            }
          });
          return const _MedicamentoSucessoDialog();
        },
      );

      if (!mounted) return;
      Navigator.of(context).pop(_MedicamentoItem.fromJson(saved));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar medicamento no servidor.'),
          backgroundColor: _MedColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _MedColors.cream,
      body: Column(
        children: [
          const _MedWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: _MedColors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chevron_left,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Voltar',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: _MedColors.darkGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _FormInputField(
                    label: 'Nome comercial do produto (mg/g)',
                    hint: 'Ex: Dipirona 500mg/g',
                    icon: Icons.search,
                    controller: _nomeController,
                  ),
                  _FormInputField(
                    label: 'Status: Disponível/Indisponível',
                    hint: 'Ex: Disponível/Indisponível',
                    icon: Icons.person_add_alt_1_outlined,
                    controller: _statusController,
                  ),
                  _FormInputField(
                    label: 'Princípio ativo',
                    hint: 'Ex: Dipirona',
                    icon: Icons.search,
                    controller: _principioController,
                  ),
                  _FormInputField(
                    label: 'Dosagem',
                    hint: 'Ex: 500mg / 50mg',
                    icon: Icons.medication_outlined,
                    controller: _dosagemController,
                  ),
                  _FormInputField(
                    label: 'Via de administração',
                    hint: 'Ex: Oral',
                    icon: Icons.person_outline,
                    controller: _viaController,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Disponibilidade',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _MedColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _MedColors.gold.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          value: _disponibilidadeLocal == 'ubs',
                          activeColor: _MedColors.green,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'Disponível nesta UBS',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: _MedColors.darkGreen,
                            ),
                          ),
                          onChanged: (_) =>
                              setState(() => _disponibilidadeLocal = 'ubs'),
                        ),
                        const Divider(height: 1),
                        CheckboxListTile(
                          value: _disponibilidadeLocal == 'caf',
                          activeColor: _MedColors.green,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'Disponível exclusivamente na CAF',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: _MedColors.darkGreen,
                            ),
                          ),
                          onChanged: (_) =>
                              setState(() => _disponibilidadeLocal = 'caf'),
                        ),
                      ],
                    ),
                  ),
                  if (_disponibilidadeLocal == 'caf') ...[
                    const SizedBox(height: 12),
                    _FormInputField(
                      label: 'Link do sistema de consulta da CAF',
                      hint: _defaultCafUrl,
                      icon: Icons.link,
                      controller: _cafUrlController,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          final urlText = _cafUrlController.text.trim().isEmpty
                              ? _defaultCafUrl
                              : _cafUrlController.text.trim();
                          final uri = Uri.tryParse(urlText);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        icon: const Icon(Icons.open_in_new, size: 17),
                        label: const Text('Acessar sistema de consulta da CAF'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _MedColors.darkGreen,
                              side: BorderSide(
                                color: _MedColors.darkGreen
                                    .withValues(alpha: 0.25),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              'Cancelar',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _saving ? null : _salvar,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _MedColors.green,
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                                  'Salvar',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _SolidGreenBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _FormInputField extends StatelessWidget {
  const _FormInputField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _MedColors.darkGreen,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              style: const TextStyle(
                fontSize: 13.5,
                color: _MedColors.darkGreen,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 12.5,
                  color: _MedColors.hintGrey,
                ),
                prefixIcon: Icon(
                  icon,
                  color: _MedColors.darkGreen,
                  size: 19,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: _MedColors.darkGreen,
                    width: 1.2,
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

class _MedicamentoSucessoDialog extends StatelessWidget {
  const _MedicamentoSucessoDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _MedColors.dialogCream,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _MedColors.gold, width: 1.6),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28, vertical: 46),
          child: Text(
            'Medicamento\nadicionado com\nsucesso!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              height: 1.35,
              color: Color(0xFF8C8773),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CABEÇALHO E BARRA INFERIOR
// -----------------------------------------------------------------------------
class _MedWaveHeader extends StatelessWidget {
  const _MedWaveHeader();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 102.0 + top,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MedWavePainter(),
            ),
          ),
          Positioned(
            top: top + 12,
            left: 18,
            child: const UbsHeaderAvatar(size: 44),
          ),
        ],
      ),
    );
  }
}

class _MedWavePainter extends CustomPainter {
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
        ..color = _MedColors.green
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

class _MedBottomBar extends StatelessWidget {
  const _MedBottomBar({required this.onHomeTap});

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
              color: _MedColors.green,
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: _MedColors.green,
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

class _SolidGreenBottomBar extends StatelessWidget {
  const _SolidGreenBottomBar({required this.onHomeTap});

  final VoidCallback onHomeTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      height: 54 + bottomPadding,
      padding: EdgeInsets.only(bottom: bottomPadding),
      color: _MedColors.green,
      child: Center(
        child: IconButton(
          onPressed: onHomeTap,
          icon: const Icon(Icons.home, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}
