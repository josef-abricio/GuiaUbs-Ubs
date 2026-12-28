import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/ubs_avatar.dart';

class _AgendaColors {
  static const Color green = Color(0xFF2E5A28);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color iconGreen = Color(0xFF3E7B36);
  static const Color reminderGreen = Color(0xFFD6E4CB);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color dayRowCream = Color(0xFFF7F1DC);
  static const Color dialogCream = Color(0xFFF5EED6);
  static const Color gold = Color(0xFFE0C15A);
  static const Color inactiveDay = Color(0xFFE0E0DA);
  static const Color subtitleGrey = Color(0xFF5D6B57);
}

({IconData? icon, String? iconAsset}) _iconForEspecialidade(String nome) {
  final lower = nome.toLowerCase();
  if (lower.contains('ginecolog')) {
    return (
      icon: null,
      iconAsset:
          'lib/IMG/agenda_inicio/material-symbols-light_female-rounded.png',
    );
  }
  if (lower.contains('pediatr')) {
    return (
      icon: null,
      iconAsset: 'lib/IMG/agenda_inicio/hugeicons_baby-01.png',
    );
  }
  if (lower.contains('cardio')) {
    return (icon: Icons.favorite_outline, iconAsset: null);
  }
  if (lower.contains('dentist')) {
    return (icon: Icons.health_and_safety_outlined, iconAsset: null);
  }
  if (lower.contains('enferm')) {
    return (icon: Icons.local_hospital_outlined, iconAsset: null);
  }
  return (icon: Icons.medical_services_outlined, iconAsset: null);
}

class _EspecialidadeOption {
  final int id;
  final String nome;
  final String descricao;

  const _EspecialidadeOption({
    required this.id,
    required this.nome,
    required this.descricao,
  });

  factory _EspecialidadeOption.fromJson(Map<String, dynamic> json) {
    return _EspecialidadeOption(
      id: (json['id'] as num).toInt(),
      nome: json['nome']?.toString() ?? '',
      descricao: json['descricao']?.toString() ?? '',
    );
  }
}

class _AtendimentoItem {
  static const List<String> statusOpcoes = [
    'Atendimento normal',
    'O médico está disponível, mas atende somente gestantes.',
    'O profissional está realizando visitas domiciliares.',
    'O atendimento está restrito a determinado programa.',
    'O atendimento foi encerrado antecipadamente.',
    'O profissional não poderá comparecer naquele dia.',
    'A unidade está realizando uma reunião interna.',
  ];

  static const List<String> avisoFlags = [
    'Sem atendimento presencial',
    'Atendimento suspenso',
    'Atendimento somente com agendamento',
    'Atendimento exclusivo para determinado público',
    'Alteração no horário de funcionamento',
  ];

  final int id;
  final int especialidadeId;
  final String especialidade;
  final String descricao;
  final String statusAtendimento;
  final String? avisoFlag;
  final String informacoesAdicionais;
  final IconData? icon;
  final String? iconAsset;
  final Set<int> diasAtivos; // 0 = Seg ... 6 = Dom

  const _AtendimentoItem({
    required this.id,
    required this.especialidadeId,
    required this.especialidade,
    required this.descricao,
    required this.statusAtendimento,
    this.avisoFlag,
    this.informacoesAdicionais = '',
    this.icon,
    this.iconAsset,
    required this.diasAtivos,
  });

  factory _AtendimentoItem.fromJson(Map<String, dynamic> json) {
    final nome = json['especialidade_nome']?.toString() ?? '';
    final visual = _iconForEspecialidade(nome);
    final dias = <int>{};
    const keys = ['seg', 'ter', 'qua', 'qui', 'sex', 'sab', 'dom'];
    for (var i = 0; i < keys.length; i++) {
      final val = json[keys[i]];
      if (val == 1 || val == true) {
        dias.add(i);
      }
    }
    final statusRaw = json['status_atendimento']?.toString().trim() ?? '';
    final flagRaw = json['aviso_flag']?.toString().trim() ?? '';
    final infoRaw = json['informacoes_adicionais']?.toString().trim() ?? '';
    return _AtendimentoItem(
      id: (json['id'] as num).toInt(),
      especialidadeId: (json['especialidade_id'] as num).toInt(),
      especialidade: nome,
      descricao: json['especialidade_descricao']?.toString() ?? '',
      statusAtendimento:
          statusRaw.isEmpty ? statusOpcoes.first : statusRaw,
      avisoFlag: flagRaw.isEmpty ? null : flagRaw,
      informacoesAdicionais: infoRaw,
      icon: visual.icon,
      iconAsset: visual.iconAsset,
      diasAtivos: dias,
    );
  }
}

String _agendaDateKey(DateTime dt) {
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

String _agendaFormatBr(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return key;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _calendarView = true;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _selectedDayKey = _agendaDateKey(DateTime.now());
  List<_AtendimentoItem> _atendimentos = [];
  bool _loading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarAtendimentos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _carregarAtendimentos() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final lista = await ApiService.getAtendimentos(ubsId: UbsSession.ubsId);
      if (!mounted) return;
      setState(() {
        _atendimentos =
            lista.map((e) => _AtendimentoItem.fromJson(e)).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os agendamentos.';
        _loading = false;
      });
    }
  }

  List<_AtendimentoItem> get _filteredAtendimentos {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _atendimentos;
    return _atendimentos.where((item) {
      return item.especialidade.toLowerCase().contains(query) ||
          item.descricao.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _abrirCadastroAtendimento([_AtendimentoItem? initialItem]) async {
    final novoItem = await Navigator.of(context).push<_AtendimentoItem>(
      MaterialPageRoute(
        builder: (_) => _CadastroAtendimentoPage(initialItem: initialItem),
      ),
    );

    if (novoItem != null && mounted) {
      setState(() {
        final index = _atendimentos.indexWhere(
          (item) => item.especialidadeId == novoItem.especialidadeId,
        );
        if (index >= 0) {
          _atendimentos[index] = novoItem;
        } else {
          _atendimentos.add(novoItem);
        }
      });
    }
  }

  Future<void> _removerAtendimento(_AtendimentoItem item) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Apagar agendamento',
      message: 'Tem certeza que deseja apagar "${item.especialidade}"?',
    );
    if (!confirmed) return;

    try {
      await ApiService.deleteAtendimento(item.id);
      if (!mounted) return;
      setState(() {
        _atendimentos.removeWhere((e) => e.id == item.id);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao apagar agendamento no servidor.'),
          backgroundColor: _AgendaColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredAtendimentos;

    return Scaffold(
      backgroundColor: _AgendaColors.cream,
      body: Column(
        children: [
          const _UbsWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PageTitleRow(
                    iconAsset: 'lib/IMG/agenda_inicio/Vector.png',
                    title: 'Agenda da UBS',
                    subtitle:
                        'Veja quais médicos estarão atendendo na\n${UbsSession.current?['nome'] ?? 'UBS'} e em quais dias.',
                  ),
                  const SizedBox(height: 14),
                  const _LembreteCard(),
                  const SizedBox(height: 16),
                  _SearchField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Calendário')),
                          selected: _calendarView,
                          onSelected: (_) =>
                              setState(() => _calendarView = true),
                          selectedColor: _AgendaColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _calendarView
                                ? Colors.white
                                : _AgendaColors.darkGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Lista')),
                          selected: !_calendarView,
                          onSelected: (_) =>
                              setState(() => _calendarView = false),
                          selectedColor: _AgendaColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: !_calendarView
                                ? Colors.white
                                : _AgendaColors.darkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _AgendaColors.darkGreen,
                        ),
                      ),
                    )
                  else if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Text(
                            _erro!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: _AgendaColors.subtitleGrey,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _carregarAtendimentos,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _AgendaColors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  else if (_calendarView)
                    _buildCalendarSection(items)
                  else if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Nenhum atendimento encontrado.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: _AgendaColors.subtitleGrey,
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _AtendimentoCard(
                          item: item,
                          onEdit: () => _abrirCadastroAtendimento(item),
                          onDelete: () => _removerAtendimento(item),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                  _AddDoctorButton(onPressed: _abrirCadastroAtendimento),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _UbsBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }

  Widget _buildCalendarSection(List<_AtendimentoItem> items) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    const weekdays = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final firstWeekday = DateTime(year, month, 1).weekday % 7;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final totalCells = firstWeekday + daysInMonth;
    final todayKey = _agendaDateKey(DateTime.now());

    final selParts = _selectedDayKey.split('-').map(int.parse).toList();
    final selDate = DateTime(selParts[0], selParts[1], selParts[2]);
    final selDayIdx = selDate.weekday - 1; // 0 = Seg ... 6 = Dom
    final dayItems =
        items.where((a) => a.diasAtivos.contains(selDayIdx)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _AgendaColors.gold, width: 1.1),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${months[month - 1]} $year',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: _AgendaColors.darkGreen,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_left,
                          color: _AgendaColors.darkGreen,
                        ),
                        onPressed: () => setState(() {
                          _currentMonth = DateTime(year, month - 1, 1);
                        }),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_right,
                          color: _AgendaColors.darkGreen,
                        ),
                        onPressed: () => setState(() {
                          _currentMonth = DateTime(year, month + 1, 1);
                        }),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _AgendaColors.subtitleGrey,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1,
                ),
                itemCount: totalCells,
                itemBuilder: (context, index) {
                  if (index < firstWeekday) return const SizedBox.shrink();
                  final day = index - firstWeekday + 1;
                  final dt = DateTime(year, month, day);
                  final key = _agendaDateKey(dt);
                  final dayIdx = dt.weekday - 1;
                  final dayAtends =
                      items.where((a) => a.diasAtivos.contains(dayIdx)).toList();
                  final isSelected = _selectedDayKey == key;
                  final isToday = todayKey == key;
                  final hasFlag = dayAtends.any((a) => a.avisoFlag != null);

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedDayKey = key),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _AgendaColors.green
                            : dayAtends.isNotEmpty
                                ? _AgendaColors.reminderGreen
                                    .withValues(alpha: 0.65)
                                : _AgendaColors.cream,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !isSelected
                            ? Border.all(color: _AgendaColors.green, width: 1.4)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : _AgendaColors.darkGreen,
                            ),
                          ),
                          if (dayAtends.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : hasFlag
                                        ? const Color(0xFFC62828)
                                        : _AgendaColors.darkGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Atendimentos em ${_agendaFormatBr(_selectedDayKey)}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _AgendaColors.darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        if (dayItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Nenhuma especialidade programada para este dia.',
              style: TextStyle(fontSize: 12.5, color: _AgendaColors.subtitleGrey),
            ),
          )
        else
          ...dayItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AtendimentoCard(
                item: item,
                onEdit: () => _abrirCadastroAtendimento(item),
                onDelete: () => _removerAtendimento(item),
              ),
            ),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// TELA DE CADASTRO DE ATENDIMENTO
// -----------------------------------------------------------------------------
class _CadastroAtendimentoPage extends StatefulWidget {
  const _CadastroAtendimentoPage({this.initialItem});

  final _AtendimentoItem? initialItem;

  @override
  State<_CadastroAtendimentoPage> createState() =>
      _CadastroAtendimentoPageState();
}

class _CadastroAtendimentoPageState extends State<_CadastroAtendimentoPage> {
  static const List<String> _diasSemana = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];

  List<_EspecialidadeOption> _especialidades = [];
  bool _loadingEsp = true;
  bool _saving = false;
  int? _especialidadeIdSelecionada;
  final TextEditingController _statusController = TextEditingController();
  final TextEditingController _flagController = TextEditingController();
  final TextEditingController _infoController = TextEditingController();
  String? _avisoFlagSelecionado;
  final Set<int> _diasSelecionados = {};

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    if (initial != null) {
      _especialidadeIdSelecionada = initial.especialidadeId;
      _statusController.text = initial.statusAtendimento;
      _avisoFlagSelecionado = initial.avisoFlag;
      _flagController.text = initial.avisoFlag ?? '';
      _infoController.text = initial.informacoesAdicionais;
      _diasSelecionados.addAll(initial.diasAtivos);
    }
    _carregarEspecialidades();
  }

  @override
  void dispose() {
    _statusController.dispose();
    _flagController.dispose();
    _infoController.dispose();
    super.dispose();
  }

  Future<void> _carregarEspecialidades() async {
    try {
      final lista = await ApiService.getEspecialidades();
      if (!mounted) return;
      setState(() {
        _especialidades =
            lista.map((e) => _EspecialidadeOption.fromJson(e)).toList();
        _loadingEsp = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingEsp = false);
    }
  }

  Future<void> _salvar() async {
    if (_saving) return;
    if (_especialidadeIdSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione uma especialidade antes de salvar.'),
          backgroundColor: _AgendaColors.darkGreen,
        ),
      );
      return;
    }

    if (_diasSelecionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione pelo menos um dia da semana.'),
          backgroundColor: _AgendaColors.darkGreen,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final statusText = _statusController.text.trim();
      final flagText = _flagController.text.trim();
      final saved = await ApiService.saveAtendimento({
        'ubs_id': UbsSession.ubsId,
        'especialidade_id': _especialidadeIdSelecionada,
        'status_atendimento': statusText.isEmpty
            ? _AtendimentoItem.statusOpcoes.first
            : statusText,
        'aviso_flag': flagText.isEmpty ? null : flagText,
        'informacoes_adicionais': _infoController.text.trim().isEmpty
            ? null
            : _infoController.text.trim(),
        'seg': _diasSelecionados.contains(0),
        'ter': _diasSelecionados.contains(1),
        'qua': _diasSelecionados.contains(2),
        'qui': _diasSelecionados.contains(3),
        'sex': _diasSelecionados.contains(4),
        'sab': _diasSelecionados.contains(5),
        'dom': _diasSelecionados.contains(6),
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          Future.delayed(const Duration(milliseconds: 1400), () {
            if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
              Navigator.of(dialogContext).pop();
            }
          });
          return const _SucessoDialog();
        },
      );

      if (!mounted) return;
      Navigator.of(context).pop(_AtendimentoItem.fromJson(saved));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar atendimento no servidor.'),
          backgroundColor: _AgendaColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AgendaColors.cream,
      body: Column(
        children: [
          const _UbsWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _PageTitleRow(
                    iconAsset: 'lib/IMG/Agenda_cadastrar/Vector.png',
                    title: 'Cadastro de\natendimento',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            _CircleBadgeIcon(
                              icon: Icons.medical_services_outlined,
                              size: 40,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Especialidade',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _AgendaColors.darkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_loadingEsp)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _AgendaColors.darkGreen,
                              ),
                            ),
                          )
                        else
                          DropdownButtonFormField<int>(
                            initialValue: _especialidadeIdSelecionada,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down,
                              color: _AgendaColors.darkGreen,
                            ),
                            hint: const Text(
                              'Selecione a especialidade ...',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFB3B0A1),
                              ),
                            ),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _AgendaColors.gold,
                                  width: 1.3,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _AgendaColors.darkGreen,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            items: _especialidades
                                .map(
                                  (esp) => DropdownMenuItem<int>(
                                    value: esp.id,
                                    child: Text(
                                      esp.nome,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: _AgendaColors.darkGreen,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(
                                  () => _especialidadeIdSelecionada = value);
                            },
                          ),
                        const SizedBox(height: 16),
                        const Text(
                          'Identificador visual (Flag de alteração)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _AgendaColors.darkGreen,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _flagController,
                          maxLength: 120,
                          onChanged: (val) {
                            final trimmed = val.trim();
                            setState(() {
                              _avisoFlagSelecionado =
                                  trimmed.isEmpty ? null : trimmed;
                            });
                          },
                          style: const TextStyle(
                            fontSize: 13,
                            color: _AgendaColors.darkGreen,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Digite uma flag ou toque nas sugestões abaixo...',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: _AgendaColors.subtitleGrey
                                  .withValues(alpha: 0.75),
                            ),
                            counterText: '',
                            filled: true,
                            fillColor: _AgendaColors.dayRowCream,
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
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('Sem aviso'),
                              selected: _avisoFlagSelecionado == null,
                              onSelected: (_) => setState(() {
                                _avisoFlagSelecionado = null;
                                _flagController.clear();
                              }),
                              selectedColor: _AgendaColors.darkGreen,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _avisoFlagSelecionado == null
                                    ? Colors.white
                                    : _AgendaColors.darkGreen,
                              ),
                            ),
                            ..._AtendimentoItem.avisoFlags.map((flag) {
                              final selected = _avisoFlagSelecionado == flag;
                              return ChoiceChip(
                                label: Text(flag),
                                selected: selected,
                                onSelected: (_) => setState(() {
                                  if (selected) {
                                    _avisoFlagSelecionado = null;
                                    _flagController.clear();
                                  } else {
                                    _avisoFlagSelecionado = flag;
                                    _flagController.text = flag;
                                  }
                                }),
                                selectedColor: const Color(0xFFB84300),
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : _AgendaColors.darkGreen,
                                ),
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Observações',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _AgendaColors.darkGreen,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _statusController,
                          maxLength: 150,
                          maxLines: 2,
                          minLines: 1,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _AgendaColors.darkGreen,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Ex.: Atendimento normal, somente gestantes...',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: _AgendaColors.subtitleGrey
                                  .withValues(alpha: 0.75),
                            ),
                            counterText: '',
                            filled: true,
                            fillColor: _AgendaColors.dayRowCream,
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
                        const SizedBox(height: 16),
                        const Text(
                          'Informações adicionais',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _AgendaColors.darkGreen,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _infoController,
                          maxLines: 3,
                          minLines: 2,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _AgendaColors.darkGreen,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Ex.: Trazer cartão do SUS, atendimento por ordem de chegada...',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: _AgendaColors.subtitleGrey
                                  .withValues(alpha: 0.75),
                            ),
                            filled: true,
                            fillColor: _AgendaColors.dayRowCream,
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
                        const SizedBox(height: 16),
                        Divider(
                          color: _AgendaColors.darkGreen.withValues(alpha: 0.4),
                          thickness: 1,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const _CircleBadgeIcon(
                              icon: Icons.calendar_today_outlined,
                              size: 40,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Dias da semana',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: _AgendaColors.darkGreen,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Selecione os dias em que o médico atende.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _AgendaColors.subtitleGrey
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ...List.generate(_diasSemana.length, (index) {
                          final selecionado = _diasSelecionados.contains(index);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                setState(() {
                                  if (selecionado) {
                                    _diasSelecionados.remove(index);
                                  } else {
                                    _diasSelecionados.add(index);
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: _AgendaColors.dayRowCream,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: selecionado
                                            ? _AgendaColors.darkGreen
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: _AgendaColors.darkGreen,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: selecionado
                                          ? const Icon(
                                              Icons.check,
                                              size: 13,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _diasSemana[index],
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: _AgendaColors.darkGreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _AgendaColors.darkGreen,
                                  side: const BorderSide(
                                    color: _AgendaColors.darkGreen,
                                    width: 1.3,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                ),
                                child: const Text(
                                  'Cancelar',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _saving ? null : _salvar,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _AgendaColors.iconGreen,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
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
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600),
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
            ),
          ),
        ],
      ),
      bottomNavigationBar: _UbsBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}

class _SucessoDialog extends StatelessWidget {
  const _SucessoDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _AgendaColors.dialogCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _AgendaColors.gold, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pop(),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28, vertical: 34),
          child: Text(
            'Informações salvas\ncom sucesso!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              height: 1.35,
              color: Color(0xFF8C8773),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// COMPONENTES COMPARTILHADOS DA PÁGINA DE AGENDA
// -----------------------------------------------------------------------------
class _UbsWaveHeader extends StatelessWidget {
  const _UbsWaveHeader();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final height = 104.0 + top;

    return SizedBox(
      height: height,
      child: Stack(
            children: [
              ClipPath(
                clipper: _AgendaWaveClipper(),
                child: Container(
                  height: height,
                  width: double.infinity,
                  color: _AgendaColors.green,
                ),
              ),
              Positioned(
                top: top + 14,
                left: 18,
                child: const UbsHeaderAvatar(size: 44),
              ),
            ],
      ),
    );
  }
}

class _AgendaWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.30,
        size.width * 0.42,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 1.05,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _PageTitleRow extends StatelessWidget {
  const _PageTitleRow({
    this.icon,
    this.iconAsset,
    required this.title,
    this.subtitle,
  });

  final IconData? icon;
  final String? iconAsset;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: iconAsset != null
              ? Image.asset(
                  iconAsset!,
                  width: 26,
                  height: 26,
                  fit: BoxFit.contain,
                )
              : Icon(icon ?? Icons.calendar_today_outlined,
                  color: _AgendaColors.darkGreen, size: 28),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: _AgendaColors.darkGreen,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.3,
                    color: _AgendaColors.subtitleGrey,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LembreteCard extends StatelessWidget {
  const _LembreteCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _AgendaColors.reminderGreen,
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const _CircleBadgeIcon(
            icon: Icons.notifications_none,
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lembrete importante',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _AgendaColors.darkGreen,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Para realizar seu agendamento, é necessário comparecer pessoalmente à ${UbsSession.current?['nome'] ?? 'UBS'}.',
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.25,
                    color: _AgendaColors.darkGreen,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '• Os dias de atendimento podem sofrer alterações.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.25,
                    color: _AgendaColors.darkGreen,
                  ),
                ),
                Text(
                  '• O agendamento é realizado somente de forma presencial na unidade.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.25,
                    color: _AgendaColors.darkGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.local_hospital_outlined,
            size: 30,
            color: _AgendaColors.darkGreen.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 13.5,
          color: _AgendaColors.darkGreen,
        ),
        decoration: InputDecoration(
          hintText: 'Buscar médico ou especialidade...',
          hintStyle: const TextStyle(
            fontSize: 13,
            color: Color(0xFFB3B0A1),
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: _AgendaColors.darkGreen,
            size: 20,
          ),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _AgendaColors.gold, width: 1.3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: _AgendaColors.darkGreen, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _AtendimentoCard extends StatelessWidget {
  const _AtendimentoCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final _AtendimentoItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const List<String> _labels = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _CircleBadgeIcon(
                icon: item.icon,
                iconAsset: item.iconAsset,
                size: 46,
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.especialidade,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _AgendaColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.descricao,
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.25,
                        color: _AgendaColors.subtitleGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Dias de atendimento',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _AgendaColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: List.generate(_labels.length, (index) {
                        final active = item.diasAtivos.contains(index);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? _AgendaColors.darkGreen
                                : _AgendaColors.inactiveDay,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _labels[index],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: active
                                  ? Colors.white
                                  : const Color(0xFF4F554C),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.avisoFlag != null && item.avisoFlag!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFDEAEA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFE8A8A8),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    size: 15,
                    color: Color(0xFFC62828),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.avisoFlag!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC62828),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: item.statusAtendimento == _AtendimentoItem.statusOpcoes.first
                  ? const Color(0xFFE6F2E9)
                  : const Color(0xFFFAEAE0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  item.statusAtendimento == _AtendimentoItem.statusOpcoes.first
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 15,
                  color: item.statusAtendimento ==
                          _AtendimentoItem.statusOpcoes.first
                      ? const Color(0xFF236539)
                      : const Color(0xFFB84300),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Observações: ${item.statusAtendimento}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: item.statusAtendimento ==
                              _AtendimentoItem.statusOpcoes.first
                          ? const Color(0xFF236539)
                          : const Color(0xFFB84300),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (item.informacoesAdicionais.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _AgendaColors.dayRowCream,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Informações adicionais: ${item.informacoesAdicionais}',
                style: const TextStyle(
                  fontSize: 11,
                  color: _AgendaColors.darkGreen,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onEdit,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: _AgendaColors.darkGreen,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Editar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _AgendaColors.darkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Color(0xFFA63A3A),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Apagar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFA63A3A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddDoctorButton extends StatelessWidget {
  const _AddDoctorButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Image.asset(
          'lib/IMG/agenda_inicio/Group.png',
          width: 22,
          height: 22,
          fit: BoxFit.contain,
        ),
        label: const Text(
          'ADICIONAR NOVO MÉDICO',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _AgendaColors.green,
          foregroundColor: Colors.white,
          elevation: 3,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _CircleBadgeIcon extends StatelessWidget {
  const _CircleBadgeIcon({
    this.icon,
    this.iconAsset,
    required this.size,
  });

  final IconData? icon;
  final String? iconAsset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: iconAsset != null ? EdgeInsets.all(size * 0.22) : null,
      decoration: const BoxDecoration(
        color: _AgendaColors.iconGreen,
        shape: BoxShape.circle,
      ),
      child: iconAsset != null
          ? Image.asset(iconAsset!, fit: BoxFit.contain)
          : Icon(icon, color: Colors.white, size: size * 0.54),
    );
  }
}

class _UbsBottomBar extends StatelessWidget {
  const _UbsBottomBar({required this.onHomeTap});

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
              color: _AgendaColors.green,
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: _AgendaColors.green,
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
