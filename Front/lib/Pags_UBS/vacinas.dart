import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/ubs_avatar.dart';

class _VacColors {
  static const Color green = Color(0xFF2B5620);
  static const Color darkGreen = Color(0xFF23531D);
  static const Color iconGreen = Color(0xFF4F7A46);
  static const Color cream = Color(0xFFFAF7EB);
  static const Color dialogCream = Color(0xFFF5EED6);
  static const Color gold = Color(0xFFE0C15A);
  static const Color textMuted = Color(0xFF5D6B57);
  static const Color availableBg = Color(0xFFD5E4CD);
  static const Color availableText = Color(0xFF2E6B27);
  static const Color unavailableBg = Color(0xFFF3D4D4);
  static const Color unavailableText = Color(0xFFA63A3A);
}

class _VacinaItem {
  final int id;
  final String nome;
  final bool disponivel;
  final String publico;
  final String data;

  const _VacinaItem({
    required this.id,
    required this.nome,
    required this.disponivel,
    required this.publico,
    required this.data,
  });

  factory _VacinaItem.fromJson(Map<String, dynamic> json) {
    return _VacinaItem(
      id: (json['id'] as num).toInt(),
      nome: json['nome']?.toString() ?? '',
      disponivel: json['disponivel'] == 1 || json['disponivel'] == true,
      publico: json['publico_alvo']?.toString() ?? 'Todas as idades',
      data: json['data_prevista']?.toString() ?? 'A definir',
    );
  }
}

String? _parseVacinaDateKey(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final br = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(text);
  if (br != null) {
    final d = int.tryParse(br.group(1) ?? '');
    final m = int.tryParse(br.group(2) ?? '');
    final y = int.tryParse(br.group(3) ?? '');
    if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
      return '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
    }
  }
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(text);
  if (iso != null) {
    final y = int.tryParse(iso.group(1) ?? '');
    final m = int.tryParse(iso.group(2) ?? '');
    final d = int.tryParse(iso.group(3) ?? '');
    if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
      return '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
    }
  }
  return null;
}

String _toDateKey(DateTime dt) {
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

String _formatBrDate(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return key;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

class VacinasPage extends StatefulWidget {
  const VacinasPage({super.key});

  @override
  State<VacinasPage> createState() => _VacinasPageState();
}

class _VacinasPageState extends State<VacinasPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _calendarView = true;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _selectedDayKey = _toDateKey(DateTime.now());
  List<_VacinaItem> _vacinas = [];
  bool _loading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarVacinas();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _carregarVacinas() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final lista = await ApiService.getVacinas(ubsId: UbsSession.ubsId);
      if (!mounted) return;
      setState(() {
        _vacinas = lista.map((e) => _VacinaItem.fromJson(e)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as vacinas.';
        _loading = false;
      });
    }
  }

  List<_VacinaItem> get _filteredVacinas {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _vacinas;
    return _vacinas.where((v) {
      return v.nome.toLowerCase().contains(query) ||
          v.publico.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _abrirFormulario({int? editIndex}) async {
    final initial = editIndex != null ? _vacinas[editIndex] : null;
    final resultado = await Navigator.of(context).push<_VacinaItem>(
      MaterialPageRoute(
        builder: (_) => CadastroVacinaPage(initialItem: initial),
      ),
    );

    if (resultado != null && mounted) {
      setState(() {
        if (editIndex != null) {
          _vacinas[editIndex] = resultado;
        } else {
          _vacinas.add(resultado);
        }
      });
    }
  }

  Future<void> _removerVacina(int originalIndex) async {
    final item = _vacinas[originalIndex];
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Apagar vacina',
      message: 'Tem certeza que deseja apagar "${item.nome}"?',
    );
    if (!confirmed) return;

    try {
      await ApiService.deleteVacina(item.id);
      if (!mounted) return;
      setState(() {
        _vacinas.removeAt(originalIndex);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao remover vacina no servidor.'),
          backgroundColor: _VacColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredVacinas;

    return Scaffold(
      backgroundColor: _VacColors.cream,
      body: Column(
        children: [
          const _VacWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _VacinasBadgeHeader(),
                  const SizedBox(height: 12),
                  _VacSearchField(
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
                          selectedColor: _VacColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _calendarView
                                ? Colors.white
                                : _VacColors.darkGreen,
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
                          selectedColor: _VacColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: !_calendarView
                                ? Colors.white
                                : _VacColors.darkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _VacColors.darkGreen,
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
                            style: const TextStyle(color: _VacColors.textMuted),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _carregarVacinas,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _VacColors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    )
                  else if (_calendarView)
                    _buildCalendarSection(filtered)
                  else if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Nenhuma vacina encontrada.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: _VacColors.textMuted,
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final originalIndex = _vacinas.indexOf(item);
                        return _VacinaCard(
                          item: item,
                          onUpdate: () =>
                              _abrirFormulario(editIndex: originalIndex),
                          onDelete: () => _removerVacina(originalIndex),
                        );
                      },
                    ),
                  const SizedBox(height: 18),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () => _abrirFormulario(),
                      icon: const Icon(Icons.add_circle_outline, size: 22),
                      label: const Text(
                        'ADICIONAR NOVA VACINA',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.4,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _VacColors.green,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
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
      bottomNavigationBar: _VacBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }

  Widget _buildCalendarSection(List<_VacinaItem> items) {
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

    final byDate = <String, List<_VacinaItem>>{};
    final continuous = <_VacinaItem>[];
    for (final v in items) {
      final key = _parseVacinaDateKey(v.data);
      if (key != null) {
        byDate.putIfAbsent(key, () => []).add(v);
      } else {
        continuous.add(v);
      }
    }

    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final firstWeekday = DateTime(year, month, 1).weekday % 7; // Dom = 0
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final totalCells = firstWeekday + daysInMonth;
    final todayKey = _toDateKey(DateTime.now());
    final selectedItems = byDate[_selectedDayKey] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _VacColors.gold, width: 1.1),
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
                      color: _VacColors.darkGreen,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left, color: _VacColors.darkGreen),
                        onPressed: () => setState(() {
                          _currentMonth = DateTime(year, month - 1, 1);
                        }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right, color: _VacColors.darkGreen),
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
                              color: _VacColors.textMuted,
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
                  final key = _toDateKey(DateTime(year, month, day));
                  final dayVacs = byDate[key] ?? [];
                  final isSelected = _selectedDayKey == key;
                  final isToday = todayKey == key;
                  final hasDisp = dayVacs.any((v) => v.disponivel);
                  final hasIndisp = dayVacs.any((v) => !v.disponivel);

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedDayKey = key),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _VacColors.green
                            : dayVacs.isNotEmpty
                                ? _VacColors.availableBg.withValues(alpha: 0.45)
                                : _VacColors.cream,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !isSelected
                            ? Border.all(color: _VacColors.green, width: 1.4)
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
                                  : _VacColors.darkGreen,
                            ),
                          ),
                          if (dayVacs.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasDisp)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white
                                          : _VacColors.availableText,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasDisp && hasIndisp)
                                  const SizedBox(width: 2),
                                if (hasIndisp)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.amber
                                          : _VacColors.unavailableText,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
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
          'Programação para ${_formatBrDate(_selectedDayKey)}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _VacColors.darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        if (selectedItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Nenhuma vacina com data específica neste dia.',
              style: TextStyle(fontSize: 12.5, color: _VacColors.textMuted),
            ),
          )
        else
          ...selectedItems.map((item) {
            final originalIndex = _vacinas.indexOf(item);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _VacinaCard(
                item: item,
                onUpdate: () => _abrirFormulario(editIndex: originalIndex),
                onDelete: () => _removerVacina(originalIndex),
              ),
            );
          }),
        if (continuous.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Disponibilidade contínua / Sem data fixa (${continuous.length})',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _VacColors.darkGreen,
            ),
          ),
          const SizedBox(height: 8),
          ...continuous.map((item) {
            final originalIndex = _vacinas.indexOf(item);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _VacinaCard(
                item: item,
                onUpdate: () => _abrirFormulario(editIndex: originalIndex),
                onDelete: () => _removerVacina(originalIndex),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _VacinasBadgeHeader extends StatelessWidget {
  const _VacinasBadgeHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 28),
              padding: const EdgeInsets.fromLTRB(28, 6, 48, 6),
              decoration: BoxDecoration(
                color: _VacColors.green,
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
                'Vacinas',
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
                color: _VacColors.green,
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
                'lib/IMG/IncialPage_UBS/Vector-3.png',
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Consulte as vacinas disponíveis na UBS Santa\nLuzia e veja as informações sobre cada uma!',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.3,
            color: _VacColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _VacSearchField extends StatelessWidget {
  const _VacSearchField({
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
          color: _VacColors.darkGreen,
        ),
        decoration: InputDecoration(
          hintText: 'Pesquisar vacina...',
          hintStyle: const TextStyle(
            fontSize: 13,
            color: Color(0xFFB3B0A1),
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: _VacColors.darkGreen,
            size: 20,
          ),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _VacColors.gold, width: 1.3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: _VacColors.darkGreen, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _VacinaCard extends StatelessWidget {
  const _VacinaCard({
    required this.item,
    required this.onUpdate,
    required this.onDelete,
  });

  final _VacinaItem item;
  final VoidCallback onUpdate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _VacColors.iconGreen,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Image.asset(
                  'lib/IMG/IncialPage_UBS/Vector-3.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nome,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: _VacColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _StatusPill(disponivel: item.disponivel),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 13,
                          color: _VacColors.darkGreen,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Público: ${item.publico}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: _VacColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: _VacColors.darkGreen,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Data: ${item.data}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: _VacColors.textMuted,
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
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onUpdate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _VacColors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Atualizar dados',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.delete_outline,
                    size: 19,
                    color: _VacColors.darkGreen,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.disponivel});

  final bool disponivel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: disponivel ? _VacColors.availableBg : _VacColors.unavailableBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: disponivel
                  ? _VacColors.availableText
                  : _VacColors.unavailableText,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            disponivel ? 'Disponível' : 'Indisponível',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: disponivel
                  ? _VacColors.availableText
                  : _VacColors.unavailableText,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TELA DE CADASTRO / ATUALIZAÇÃO DE VACINA
// -----------------------------------------------------------------------------
class CadastroVacinaPage extends StatefulWidget {
  const CadastroVacinaPage({super.key, this.initialItem});

  final _VacinaItem? initialItem;

  @override
  State<CadastroVacinaPage> createState() => _CadastroVacinaPageState();
}

class _CadastroVacinaPageState extends State<CadastroVacinaPage> {
  late final TextEditingController _nomeController;
  late final TextEditingController _publicoController;
  late final TextEditingController _dataController;
  bool _disponivel = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nomeController =
        TextEditingController(text: widget.initialItem?.nome ?? '');
    _publicoController =
        TextEditingController(text: widget.initialItem?.publico ?? '');
    _dataController =
        TextEditingController(text: widget.initialItem?.data ?? '');
    _disponivel = widget.initialItem?.disponivel ?? true;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _publicoController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_saving) return;
    final nome = _nomeController.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o nome da vacina.'),
          backgroundColor: _VacColors.darkGreen,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final payload = {
      'ubs_id': UbsSession.ubsId,
      'nome': nome,
      'disponivel': _disponivel,
      'publico_alvo': _publicoController.text.trim().isEmpty
          ? 'Todas as idades'
          : _publicoController.text.trim(),
      'data_prevista': _dataController.text.trim().isEmpty
          ? 'A definir'
          : _dataController.text.trim(),
    };

    try {
      final saved = widget.initialItem != null
          ? await ApiService.updateVacina(widget.initialItem!.id, payload)
          : await ApiService.createVacina(payload);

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
          return const _VacinaSucessoDialog();
        },
      );

      if (!mounted) return;
      Navigator.of(context).pop(_VacinaItem.fromJson(saved));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar vacina no servidor.'),
          backgroundColor: _VacColors.darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _VacColors.cream,
      body: Column(
        children: [
          const _VacWaveHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _VacinasBadgeHeader(),
                  const SizedBox(height: 16),
                  Container(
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
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: const BoxDecoration(
                            color: _VacColors.green,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(18),
                            ),
                          ),
                          child: const Text(
                            'CADASTRAR INFORMAÇÕES',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: _VacColors.iconGreen,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Image.asset(
                                      'lib/IMG/IncialPage_UBS/Vector-3.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        TextField(
                                          controller: _nomeController,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w500,
                                            color: _VacColors.darkGreen,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText: 'Nome da vacina',
                                            hintStyle: TextStyle(
                                              fontSize: 14.5,
                                              color: _VacColors.darkGreen,
                                            ),
                                            isDense: true,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              vertical: 4,
                                            ),
                                            border: InputBorder.none,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: () => setState(
                                            () => _disponivel = !_disponivel,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _disponivel
                                                  ? _VacColors.availableBg
                                                  : _VacColors.unavailableBg,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              'Status: ${_disponivel ? 'Disponível' : 'Indisponível'} (toque para alterar)',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w500,
                                                color: _disponivel
                                                    ? _VacColors.availableText
                                                    : _VacColors.unavailableText,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.person_outline,
                                              size: 14,
                                              color: _VacColors.darkGreen,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: TextField(
                                                controller: _publicoController,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: _VacColors.darkGreen,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  hintText: 'Público:',
                                                  hintStyle: TextStyle(
                                                    fontSize: 11.5,
                                                    color: _VacColors.textMuted,
                                                  ),
                                                  isDense: true,
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                    vertical: 4,
                                                  ),
                                                  border: InputBorder.none,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_outlined,
                                              size: 13,
                                              color: _VacColors.darkGreen,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: TextField(
                                                controller: _dataController,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: _VacColors.darkGreen,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  hintText: 'Data:',
                                                  hintStyle: TextStyle(
                                                    fontSize: 11.5,
                                                    color: _VacColors.textMuted,
                                                  ),
                                                  isDense: true,
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                    vertical: 4,
                                                  ),
                                                  border: InputBorder.none,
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
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _VacColors.darkGreen,
                                      side: const BorderSide(
                                        color: _VacColors.darkGreen,
                                        width: 1,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      'Cancelar',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ElevatedButton(
                                    onPressed: _saving ? null : _salvar,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _VacColors.green,
                                      foregroundColor: Colors.white,
                                      elevation: 1,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: _saving
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Salvar',
                                            style: TextStyle(fontSize: 11.5),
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
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _VacBottomBar(
        onHomeTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }

  Widget _buildCalendarSection(List<_VacinaItem> items) {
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

    final byDate = <String, List<_VacinaItem>>{};
    final continuous = <_VacinaItem>[];
    for (final v in items) {
      final key = _parseVacinaDateKey(v.data);
      if (key != null) {
        byDate.putIfAbsent(key, () => []).add(v);
      } else {
        continuous.add(v);
      }
    }

    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final firstWeekday = DateTime(year, month, 1).weekday % 7; // Dom = 0
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final totalCells = firstWeekday + daysInMonth;
    final todayKey = _toDateKey(DateTime.now());
    final selectedItems = byDate[_selectedDayKey] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _VacColors.gold, width: 1.1),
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
                      color: _VacColors.darkGreen,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left, color: _VacColors.darkGreen),
                        onPressed: () => setState(() {
                          _currentMonth = DateTime(year, month - 1, 1);
                        }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right, color: _VacColors.darkGreen),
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
                              color: _VacColors.textMuted,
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
                  final key = _toDateKey(DateTime(year, month, day));
                  final dayVacs = byDate[key] ?? [];
                  final isSelected = _selectedDayKey == key;
                  final isToday = todayKey == key;
                  final hasDisp = dayVacs.any((v) => v.disponivel);
                  final hasIndisp = dayVacs.any((v) => !v.disponivel);

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedDayKey = key),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _VacColors.green
                            : dayVacs.isNotEmpty
                                ? _VacColors.availableBg.withValues(alpha: 0.45)
                                : _VacColors.cream,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !isSelected
                            ? Border.all(color: _VacColors.green, width: 1.4)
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
                                  : _VacColors.darkGreen,
                            ),
                          ),
                          if (dayVacs.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasDisp)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white
                                          : _VacColors.availableText,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasDisp && hasIndisp)
                                  const SizedBox(width: 2),
                                if (hasIndisp)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.amber
                                          : _VacColors.unavailableText,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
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
          'Programação para ${_formatBrDate(_selectedDayKey)}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _VacColors.darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        if (selectedItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Nenhuma vacina com data específica neste dia.',
              style: TextStyle(fontSize: 12.5, color: _VacColors.textMuted),
            ),
          )
        else
          ...selectedItems.map((item) {
            final originalIndex = _vacinas.indexOf(item);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _VacinaCard(
                item: item,
                onUpdate: () => _abrirFormulario(editIndex: originalIndex),
                onDelete: () => _removerVacina(originalIndex),
              ),
            );
          }),
        if (continuous.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Disponibilidade contínua / Sem data fixa (${continuous.length})',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _VacColors.darkGreen,
            ),
          ),
          const SizedBox(height: 8),
          ...continuous.map((item) {
            final originalIndex = _vacinas.indexOf(item);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _VacinaCard(
                item: item,
                onUpdate: () => _abrirFormulario(editIndex: originalIndex),
                onDelete: () => _removerVacina(originalIndex),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _VacinaSucessoDialog extends StatelessWidget {
  const _VacinaSucessoDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _VacColors.dialogCream,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _VacColors.gold, width: 1.6),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 28, vertical: 48),
          child: Text(
            'Vacina adicionada\ncom sucesso!',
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
class _VacWaveHeader extends StatelessWidget {
  const _VacWaveHeader();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final height = 122.0 + top;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _VacWavePainter()),
          ),
          Positioned(
            top: top + 16,
            left: 18,
            right: 20,
            child: Row(
              children: [
                const UbsHeaderAvatar(size: 44),
                const Spacer(),
                const Icon(Icons.menu, color: Colors.white, size: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VacWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..lineTo(0, size.height * 0.94)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.68,
        size.width * 0.36,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.78,
        size.width * 0.72,
        size.height * 0.95,
        size.width,
        size.height * 0.84,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = _VacColors.green
        ..style = PaintingStyle.fill,
    );

    final borderPath = Path()
      ..moveTo(0, size.height * 0.94)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.68,
        size.width * 0.36,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.78,
        size.width * 0.72,
        size.height * 0.95,
        size.width,
        size.height * 0.84,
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

class _VacBottomBar extends StatelessWidget {
  const _VacBottomBar({required this.onHomeTap});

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
              color: _VacColors.green,
            ),
          ),
          Positioned(
            top: 0,
            child: Material(
              color: _VacColors.green,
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
