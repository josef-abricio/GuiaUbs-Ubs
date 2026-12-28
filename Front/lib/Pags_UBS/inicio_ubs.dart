import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import '../widgets/ubs_avatar.dart';
import 'agenda.dart';
import 'campanhas.dart';
import 'medicamentos.dart';
import 'perfil.dart';
import 'qr_code.dart';
import 'vacinas.dart';

class InicioUBS extends StatefulWidget {
  const InicioUBS({super.key});

  static const Color _green = Color(0xFF2B5620);
  static const Color _darkGreen = Color(0xFF23531D);
  static const Color _iconGreen = Color(0xFF4F7A46);
  static const Color _cardSage = Color(0xFFAEC09E);
  static const Color _cardSageBorder = Color(0xFF4E7A46);
  static const Color _gold = Color(0xFFE4C327);
  static const Color _infoGreen = Color(0xFFD1E0C4);
  static const Color _cream = Color(0xFFFAF7EB);

  @override
  State<InicioUBS> createState() => _InicioUBSState();
}

class _InicioUBSState extends State<InicioUBS> {
  String _nome = UbsSession.current?['nome']?.toString() ?? 'UBS';
  String? _imagemUrl = UbsSession.current?['imagem_url']?.toString();

  @override
  void initState() {
    super.initState();
    _carregarResumoUbs();
  }

  Future<void> _carregarResumoUbs() async {
    try {
      final json = await ApiService.getUbs(UbsSession.ubsId);
      if (!mounted) return;
      UbsSession.update(json);
      setState(() {
        _nome = json['nome']?.toString() ?? _nome;
        _imagemUrl = json['imagem_url']?.toString();
      });
    } catch (_) {
      // Mantém valores padrão se o servidor estiver offline
    }
  }

  Future<void> _openPerfil() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PerfilPage()),
    );
    _carregarResumoUbs();
  }

  Future<void> _openQr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const UbsQrPage()),
    );
    _carregarResumoUbs();
  }

  void _openSection(BuildContext context, String title) {
    if (title == 'Agenda') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AgendaPage()),
      );
    } else if (title == 'Medicamentos') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MedicamentosPage()),
      );
    } else if (title == 'Vacinas') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const VacinasPage()),
      );
    } else if (title == 'Campanhas') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CampanhasPage()),
      );
    }
  }

  void _openQuickActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: InicioUBS._cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Acesso rápido',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: InicioUBS._darkGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined, color: InicioUBS._darkGreen),
                  title: const Text('Agenda da UBS'),
                  subtitle: const Text('Atualizar dias, observações, flags e calendário'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openSection(context, 'Agenda');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.vaccines_outlined, color: InicioUBS._darkGreen),
                  title: const Text('Vacinas'),
                  subtitle: const Text('Gerenciar programação no calendário'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openSection(context, 'Vacinas');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.medication_outlined, color: InicioUBS._darkGreen),
                  title: const Text('Medicamentos'),
                  subtitle: const Text('Cadastrar disponibilidade na UBS ou CAF'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openSection(context, 'Medicamentos');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.campaign_outlined, color: InicioUBS._darkGreen),
                  title: const Text('Campanhas e Avisos'),
                  subtitle: const Text('Publicar comunicados, eventos e ações'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openSection(context, 'Campanhas');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.qr_code_2, color: InicioUBS._darkGreen),
                  title: const Text('QR Code da UBS'),
                  subtitle: const Text('Exibir e compartilhar o QR de vinculação'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openQr();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InicioUBS._cream,
      body: Column(
        children: [
          _Header(
            nome: _nome,
            imagemUrl: _imagemUrl,
            onProfileTap: _openPerfil,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
              child: Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _openQuickActions,
                    child: const _NovoRegistroCard(),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 1.2,
                    color: InicioUBS._darkGreen.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 18),
                  _MenuGrid(
                    onItemTap: (title) => _openSection(context, title),
                  ),
                  const SizedBox(height: 20),
                  const _InfoCard(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const _BottomBar(),
    );
  }
}

// -----------------------------------------------------------------------------
// CABEÇALHO VERDE COM ONDA + SAUDAÇÃO
// -----------------------------------------------------------------------------
class _Header extends StatelessWidget {
  const _Header({
    required this.nome,
    required this.imagemUrl,
    required this.onProfileTap,
  });

  final String nome;
  final String? imagemUrl;
  final VoidCallback onProfileTap;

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
            child: CustomPaint(
              painter: _HeaderWavePainter(),
            ),
          ),
          Positioned(
            top: top + 20,
            left: 18,
            right: 20,
            child: Row(
              children: [
                UbsHeaderAvatar(
                  imageUrl: imagemUrl,
                  size: 48,
                  onTap: onProfileTap,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Seja bem-vindo, $nome!',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onProfileTap,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Image.asset(
                      'lib/IMG/IncialPage_UBS/Vector-5.png',
                      width: 26,
                      height: 26,
                      fit: BoxFit.contain,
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

class _HeaderWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()
      ..lineTo(0, size.height * 0.95)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.72,
        size.width * 0.36,
        size.height * 0.75,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.80,
        size.width * 0.72,
        size.height * 0.96,
        size.width,
        size.height * 0.83,
      )
      ..lineTo(size.width, 0)
      ..close();

    final fillPaint = Paint()
      ..color = InicioUBS._green
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final waveBorderPath = Path()
      ..moveTo(0, size.height * 0.95)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.88,
        size.width * 0.22,
        size.height * 0.72,
        size.width * 0.36,
        size.height * 0.75,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.80,
        size.width * 0.72,
        size.height * 0.96,
        size.width,
        size.height * 0.83,
      );

    final borderPaint = Paint()
      ..color = const Color(0xFF5D8A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawPath(waveBorderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// -----------------------------------------------------------------------------
// CARD NOVO REGISTRO (BORDA DUPLA)
// -----------------------------------------------------------------------------
class _NovoRegistroCard extends StatelessWidget {
  const _NovoRegistroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: InicioUBS._cardSage,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: InicioUBS._cardSageBorder.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: InicioUBS._darkGreen.withValues(alpha: 0.65),
            width: 1.1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: InicioUBS._gold,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 14),
            const Text(
              'Novo Registro',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: InicioUBS._darkGreen,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Adicione uma nova informação\npara sua UBS',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                color: InicioUBS._darkGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// GRID DE OPÇÕES
// -----------------------------------------------------------------------------
class _MenuItemData {
  final String title;
  final String subtitle;
  final String iconAsset;

  const _MenuItemData({
    required this.title,
    required this.subtitle,
    required this.iconAsset,
  });
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.onItemTap});

  final ValueChanged<String> onItemTap;

  static const List<_MenuItemData> _items = [
    _MenuItemData(
      title: 'Agenda',
      subtitle: 'Confira e gerencie os agendamentos',
      iconAsset: 'lib/IMG/IncialPage_UBS/Vector-1.png',
    ),
    _MenuItemData(
      title: 'Medicamentos',
      subtitle: 'Confira e gerencie os Medicamentos',
      iconAsset: 'lib/IMG/IncialPage_UBS/Vector-4.png',
    ),
    _MenuItemData(
      title: 'Vacinas',
      subtitle: 'Confira e gerencie as vacinas',
      iconAsset: 'lib/IMG/IncialPage_UBS/Vector-3.png',
    ),
    _MenuItemData(
      title: 'Campanhas',
      subtitle: 'Confira e gerencie as Campanhas',
      iconAsset: 'lib/IMG/IncialPage_UBS/Vector-2.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 86,
      ),
      itemBuilder: (context, index) {
        final item = _items[index];
        return _MenuCard(item: item, onTap: () => onItemTap(item.title));
      },
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item, required this.onTap});

  final _MenuItemData item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: InicioUBS._iconGreen,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    item.iconAsset,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: InicioUBS._darkGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9,
                          height: 1.2,
                          color: InicioUBS._darkGreen,
                        ),
                      ),
                    ],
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

// -----------------------------------------------------------------------------
// CARD INFORMATIVO
// -----------------------------------------------------------------------------
class _InfoCard extends StatelessWidget {
  const _InfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: InicioUBS._infoGreen,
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
              color: InicioUBS._cream,
            ),
            child: const Icon(
              Icons.favorite_border,
              color: InicioUBS._darkGreen,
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
                color: InicioUBS._darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// BARRA INFERIOR COM BOTÃO HOME
// -----------------------------------------------------------------------------
class _BottomBar extends StatelessWidget {
  const _BottomBar();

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
              color: InicioUBS._green,
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: InicioUBS._green,
                shape: BoxShape.circle,
                border: Border.all(color: InicioUBS._cream, width: 2),
              ),
              child: const Icon(Icons.home, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}
