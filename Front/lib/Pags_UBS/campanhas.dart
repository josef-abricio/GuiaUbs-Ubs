import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/ubs_avatar.dart';

class _CampColors {
  static const Color green = Color(0xFF2B5620);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color cardSage = Color(0xFFAEC09E);
  static const Color cardSageBorder = Color(0xFF4E7A46);
  static const Color gold = Color(0xFFE4C327);
  static const Color borderGold = Color(0xFFE0C15A);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color circleCream = Color(0xFFF5EED6);
  static const Color textMuted = Color(0xFF5D6B57);
  static const Color hintGrey = Color(0xFFA09C8B);
}

class _CampanhaItem {
  static const List<String> categoriaFlags = [
    'Campanha',
    'Evento',
    'Corrida',
    'Encontro',
    'Ação pontual',
    'Comunicado geral',
  ];

  final int id;
  final String titulo;
  final String categoriaFlag;
  final String descricao;
  final String localizacao;
  final String dataInicio;
  final String dataFim;
  final String publicoAlvo;
  final String horarioRealizacao;
  final String servicosOfertados;
  final String atividadesDisponiveis;
  final bool publicada;

  const _CampanhaItem({
    required this.id,
    required this.titulo,
    this.categoriaFlag = 'Campanha',
    required this.descricao,
    required this.localizacao,
    required this.dataInicio,
    required this.dataFim,
    this.publicoAlvo = '',
    this.horarioRealizacao = '',
    this.servicosOfertados = '',
    this.atividadesDisponiveis = '',
    this.publicada = false,
  });

  factory _CampanhaItem.fromJson(Map<String, dynamic> json) {
    final flag = json['categoria_flag']?.toString().trim() ?? '';
    return _CampanhaItem(
      id: (json['id'] as num).toInt(),
      titulo: json['titulo']?.toString() ?? '',
      categoriaFlag: flag.isEmpty ? 'Campanha' : flag,
      descricao: json['descricao']?.toString() ?? '',
      localizacao: json['localizacao']?.toString() ?? '',
      dataInicio: json['data_inicio']?.toString() ?? '',
      dataFim: json['data_fim']?.toString() ?? '',
      publicoAlvo: json['publico_alvo']?.toString() ?? '',
      horarioRealizacao: json['horario_realizacao']?.toString() ?? '',
      servicosOfertados: json['servicos_ofertados']?.toString() ?? '',
      atividadesDisponiveis: json['atividades_disponiveis']?.toString() ?? '',
      publicada: json['publicada'] == 1 || json['publicada'] == true,
    );
  }

  String get periodoTexto {
    if (dataInicio.isEmpty && dataFim.isEmpty) return 'Data e Horário';
    if (dataFim.isEmpty) return dataInicio;
    if (dataInicio.isEmpty) return dataFim;
    return '$dataInicio - $dataFim';
  }
}

class CampanhasPage extends StatefulWidget {
  const CampanhasPage({super.key});

  @override
  State<CampanhasPage> createState() => _CampanhasPageState();
}

class _CampanhasPageState extends State<CampanhasPage> {
  List<_CampanhaItem> _campanhas = [];
  bool _loading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarCampanhas();
  }

  Future<void> _carregarCampanhas() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final lista = await ApiService.getCampanhas(ubsId: UbsSession.ubsId);
      if (!mounted) return;
      setState(() {
        _campanhas = lista.map((e) => _CampanhaItem.fromJson(e)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as campanhas.';
        _loading = false;
      });
    }
  }

  Future<void> _abrirFormulario({int? editIndex}) async {
    final initial = editIndex != null ? _campanhas[editIndex] : null;
    final resultado = await Navigator.of(context).push<_CampanhaItem>(
      MaterialPageRoute(
        builder: (_) => CadastroCampanhaPage(initialItem: initial),
      ),
    );

    if (resultado != null && mounted) {
      setState(() {
        if (editIndex != null) {
          _campanhas[editIndex] = resultado;
        } else {
          _campanhas.insert(0, resultado);
        }
      });
    }
  }

  Future<void> _apagarCampanha(int index) async {
    final item = _campanhas[index];
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Apagar campanha',
      message: 'Tem certeza que deseja apagar "${item.titulo}"?',
    );
    if (!confirmed) return;

    try {
      await ApiService.deleteCampanha(item.id);
      if (!mounted) return;
      setState(() {
        _campanhas.removeAt(index);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao apagar campanha no servidor.'),
          backgroundColor: _CampColors.darkGreen,
        ),
      );
    }
  }

  Future<void> _publicarCampanha(int index) async {
    final item = _campanhas[index];
    try {
      final updated = await ApiService.publicarCampanha(item.id);
      if (!mounted) return;
      setState(() {
        _campanhas[index] = _CampanhaItem.fromJson(updated);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Campanha "${item.titulo}" publicada com sucesso!'),
          backgroundColor: _CampColors.darkGreen,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao publicar campanha.'),
          backgroundColor: _CampColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _CampColors.cream,
      body: Column(
        children: [
          const _CampWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _CampanhasBadge(),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _CampColors.darkGreen,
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
                            style: const TextStyle(color: _CampColors.textMuted),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _carregarCampanhas,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _CampColors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  else if (_campanhas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Nenhuma campanha cadastrada.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: _CampColors.textMuted,
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _campanhas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        return _CampanhaCard(
                          item: _campanhas[index],
                          onDelete: () => _apagarCampanha(index),
                          onEdit: () => _abrirFormulario(editIndex: index),
                          onPublish: () => _publicarCampanha(index),
                        );
                      },
                    ),
                  const SizedBox(height: 18),
                  _AdicionarCampanhaButton(
                    onPressed: () => _abrirFormulario(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _CampBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _CampanhasBadge extends StatelessWidget {
  const _CampanhasBadge();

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
            padding: const EdgeInsets.fromLTRB(44, 5, 44, 5),
            decoration: BoxDecoration(
              color: _CampColors.green,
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
              'Campanhas',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _CampColors.green,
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
              'lib/IMG/IncialPage_UBS/Vector-2.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampanhaCard extends StatelessWidget {
  const _CampanhaCard({
    required this.item,
    required this.onDelete,
    required this.onEdit,
    required this.onPublish,
  });

  final _CampanhaItem item;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _CampColors.borderGold.withValues(alpha: 0.75),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: _CampColors.circleCream,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.image_outlined,
                  size: 34,
                  color: Color(0xFF7D7863),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2EEFB),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.categoriaFlag,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1565B8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: _CampColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.descricao,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.25,
                        color: _CampColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Público-alvo: ${item.publicoAlvo.isNotEmpty ? item.publicoAlvo : 'Toda a comunidade'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _CampColors.darkGreen,
                      ),
                    ),
                    if (item.servicosOfertados.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Serviços: ${item.servicosOfertados}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: _CampColors.textMuted,
                        ),
                      ),
                    ],
                    if (item.atividadesDisponiveis.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Atividades: ${item.atividadesDisponiveis}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: _CampColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13.5,
                          color: _CampColors.darkGreen,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.localizacao,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: _CampColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12.5,
                          color: _CampColors.darkGreen,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.periodoTexto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: _CampColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CardActionChip(
                  icon: Icons.delete_outline,
                  label: 'Apagar',
                  onTap: onDelete,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CardActionChip(
                  icon: Icons.edit,
                  label: 'Editar',
                  onTap: onEdit,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CardActionChip(
                  icon: Icons.save,
                  label: item.publicada ? 'Publicado' : 'Publicar',
                  onTap: onPublish,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardActionChip extends StatelessWidget {
  const _CardActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _CampColors.green,
      borderRadius: BorderRadius.circular(10),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 15),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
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

class _AdicionarCampanhaButton extends StatelessWidget {
  const _AdicionarCampanhaButton({required this.onPressed});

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
        color: _CampColors.green,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                const SizedBox(width: 14),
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
                    'Adicionar\ncampanha',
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

// -----------------------------------------------------------------------------
// TELA DE CADASTRO / EDIÇÃO DE CAMPANHA
// -----------------------------------------------------------------------------
class CadastroCampanhaPage extends StatefulWidget {
  const CadastroCampanhaPage({super.key, this.initialItem});

  final _CampanhaItem? initialItem;

  @override
  State<CadastroCampanhaPage> createState() => _CadastroCampanhaPageState();
}

class _CadastroCampanhaPageState extends State<CadastroCampanhaPage> {
  late final TextEditingController _tituloController;
  late final TextEditingController _flagController;
  late final TextEditingController _descricaoController;
  late final TextEditingController _localizacaoController;
  late final TextEditingController _inicioController;
  late final TextEditingController _fimController;
  late final TextEditingController _publicoController;
  late final TextEditingController _horarioController;
  late final TextEditingController _servicosController;
  late final TextEditingController _atividadesController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tituloController =
        TextEditingController(text: widget.initialItem?.titulo ?? '');
    _flagController = TextEditingController(
        text: widget.initialItem?.categoriaFlag ?? 'Campanha');
    _descricaoController =
        TextEditingController(text: widget.initialItem?.descricao ?? '');
    _localizacaoController =
        TextEditingController(text: widget.initialItem?.localizacao ?? '');
    _inicioController =
        TextEditingController(text: widget.initialItem?.dataInicio ?? '');
    _fimController =
        TextEditingController(text: widget.initialItem?.dataFim ?? '');
    _publicoController =
        TextEditingController(text: widget.initialItem?.publicoAlvo ?? '');
    _horarioController = TextEditingController(
        text: widget.initialItem?.horarioRealizacao ?? '');
    _servicosController = TextEditingController(
        text: widget.initialItem?.servicosOfertados ?? '');
    _atividadesController = TextEditingController(
        text: widget.initialItem?.atividadesDisponiveis ?? '');
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _flagController.dispose();
    _descricaoController.dispose();
    _localizacaoController.dispose();
    _inicioController.dispose();
    _fimController.dispose();
    _publicoController.dispose();
    _horarioController.dispose();
    _servicosController.dispose();
    _atividadesController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_saving) return;
    final titulo = _tituloController.text.trim();
    if (titulo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o título da campanha.'),
          backgroundColor: _CampColors.darkGreen,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final payload = {
      'ubs_id': UbsSession.ubsId,
      'titulo': titulo,
      'categoria_flag': _flagController.text.trim().isEmpty
          ? 'Campanha'
          : _flagController.text.trim(),
      'descricao': _descricaoController.text.trim().isEmpty
          ? 'Descrição sobre a campanha.'
          : _descricaoController.text.trim(),
      'localizacao': _localizacaoController.text.trim().isEmpty
          ? (UbsSession.current?['nome']?.toString() ?? 'UBS')
          : _localizacaoController.text.trim(),
      'data_inicio': _inicioController.text.trim(),
      'data_fim': _fimController.text.trim(),
      'publico_alvo': _publicoController.text.trim(),
      'horario_realizacao': _horarioController.text.trim(),
      'servicos_ofertados': _servicosController.text.trim(),
      'atividades_disponiveis': _atividadesController.text.trim(),
      'publicada': widget.initialItem?.publicada ?? false,
    };

    try {
      final saved = widget.initialItem != null
          ? await ApiService.updateCampanha(widget.initialItem!.id, payload)
          : await ApiService.createCampanha(payload);

      if (!mounted) return;
      Navigator.of(context).pop(_CampanhaItem.fromJson(saved));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar campanha no servidor.'),
          backgroundColor: _CampColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _CampColors.cream,
      body: Column(
        children: [
          const _CampWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
                              color: _CampColors.green,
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
                              color: _CampColors.darkGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AlterarImagemCampanhaCard(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Seleção de imagem disponível em breve.'),
                          backgroundColor: _CampColors.darkGreen,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Título da campanha',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _tituloController,
                    hint: 'Insira o título do comunicado ou campanha',
                    icon: Icons.text_fields,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Classificação / Identificador (Flag)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _flagController,
                    hint: 'Ex: Evento, Campanha, Corrida, Encontro...',
                    icon: Icons.flag_outlined,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _CampanhaItem.categoriaFlags.map((flag) {
                      final selected = _flagController.text.trim() == flag;
                      return ChoiceChip(
                        label: Text(flag),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _flagController.text = flag),
                        selectedColor: _CampColors.green,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : _CampColors.darkGreen,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Descrição da campanha',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _CampColors.borderGold,
                        width: 1.2,
                      ),
                    ),
                    child: TextField(
                      controller: _descricaoController,
                      maxLines: 5,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _CampColors.darkGreen,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Descreva os detalhes da campanha...',
                        hintStyle: TextStyle(
                          fontSize: 12.5,
                          color: _CampColors.hintGrey,
                        ),
                        contentPadding: EdgeInsets.all(14),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Público-alvo',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _publicoController,
                    hint: 'Ex: Pessoas idosas, gestantes...',
                    icon: Icons.groups_outlined,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Horários de realização',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _horarioController,
                    hint: 'Ex: 08:00 às 16:30 ou A ser informado pela UBS',
                    icon: Icons.access_time,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Serviços ofertados',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _servicosController,
                    hint: 'Ex: Testes rápidos, Atendimento psicológico, Orientações',
                    icon: Icons.medical_services_outlined,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Atividades disponíveis',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _atividadesController,
                    hint: 'Ex: Rodas de conversa, aferição de pressão...',
                    icon: Icons.event_note_outlined,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Localização',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _GoldBorderField(
                    controller: _localizacaoController,
                    hint: 'Insira a localização da campanha',
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Período da campanha',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _CampColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: _GoldBorderField(
                          controller: _inicioController,
                          hint: 'Data de início',
                          icon: Icons.calendar_today_outlined,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '-',
                          style: TextStyle(
                            fontSize: 16,
                            color: _CampColors.darkGreen,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _GoldBorderField(
                          controller: _fimController,
                          hint: 'Data de fim',
                          icon: Icons.calendar_today_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _salvar,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save, size: 18),
                      label: const Text(
                        'Salvar campanha',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _CampColors.green,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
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
      bottomNavigationBar: _CampBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _AlterarImagemCampanhaCard extends StatelessWidget {
  const _AlterarImagemCampanhaCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: _CampColors.cardSage,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _CampColors.cardSageBorder.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _CampColors.darkGreen.withValues(alpha: 0.65),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _CampColors.gold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  children: [
                    Text(
                      'Alterar a imagem da Registro',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _CampColors.darkGreen,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Toque para adicionar ou trocar\na imagem',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.25,
                        color: _CampColors.darkGreen,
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

class _GoldBorderField extends StatelessWidget {
  const _GoldBorderField({
    required this.controller,
    required this.hint,
    required this.icon,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(
          fontSize: 13,
          color: _CampColors.darkGreen,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontSize: 12,
            color: _CampColors.hintGrey,
          ),
          prefixIcon: Icon(
            icon,
            size: 18,
            color: _CampColors.hintGrey,
          ),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: _CampColors.borderGold,
              width: 1.2,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: _CampColors.darkGreen,
              width: 1.4,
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
class _CampWaveHeader extends StatelessWidget {
  const _CampWaveHeader();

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
              painter: _CampWavePainter(),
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

class _CampWavePainter extends CustomPainter {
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
        ..color = _CampColors.green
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

class _CampBottomBar extends StatelessWidget {
  const _CampBottomBar({required this.onHomeTap});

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
              color: _CampColors.green,
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: _CampColors.green,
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
