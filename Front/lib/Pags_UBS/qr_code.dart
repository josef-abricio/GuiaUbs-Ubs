import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';

class UbsQrPage extends StatefulWidget {
  const UbsQrPage({super.key});

  @override
  State<UbsQrPage> createState() => _UbsQrPageState();
}

class _UbsQrPageState extends State<UbsQrPage> {
  static const Color _green = Color(0xFF2B5620);
  static const Color _darkGreen = Color(0xFF23531D);
  static const Color _cardSage = Color(0xFFAEC09E);
  static const Color _cardSageBorder = Color(0xFF4E7A46);
  static const Color _cream = Color(0xFFFAF7EB);
  static const Color _textMuted = Color(0xFF5D6B57);
  static const Color _infoGreen = Color(0xFFD1E0C4);

  Map<String, dynamic>? _dados;
  bool _loading = true;
  bool _sharing = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final json = await ApiService.getUbs(UbsSession.ubsId);
      if (!mounted) return;
      UbsSession.update(json);
      setState(() {
        _dados = json;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o QR Code da unidade.';
        _loading = false;
      });
    }
  }

  String? get _codigo {
    final codigo = _dados?['codigo_publico']?.toString().trim();
    if (codigo == null || codigo.isEmpty) return null;
    return codigo;
  }

  String? get _link {
    final codigo = _codigo;
    if (codigo == null) return null;
    return '${ApiService.publicSiteUrl}/vincular?codigo=${Uri.encodeComponent(codigo)}';
  }

  String get _nome => _dados?['nome']?.toString() ?? 'UBS';

  Future<void> _copiarLink() async {
    final link = _link;
    if (link == null) return;
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link do QR Code copiado.'),
        backgroundColor: _darkGreen,
      ),
    );
  }

  Future<void> _compartilharQr() async {
    final link = _link;
    final codigo = _codigo;
    if (link == null || codigo == null || _sharing) return;

    setState(() => _sharing = true);
    try {
      final painter = QrPainter(
        data: link,
        version: QrVersions.auto,
        gapless: true,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: _darkGreen,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: _darkGreen,
        ),
      );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const imageSize = 1024.0;
      const margin = 56.0;
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, imageSize, imageSize),
        Paint()..color = Colors.white,
      );
      canvas.save();
      canvas.translate(margin, margin);
      painter.paint(
        canvas,
        const Size(imageSize - margin * 2, imageSize - margin * 2),
      );
      canvas.restore();
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        imageSize.toInt(),
        imageSize.toInt(),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      if (data == null) {
        throw Exception('Não foi possível gerar a imagem do QR Code.');
      }
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'qr-code-$codigo.png',
            ),
          ],
          text: 'QR Code da $_nome. Link: $link',
          subject: 'QR Code - $_nome',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível compartilhar o QR Code.'),
          backgroundColor: _darkGreen,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  Material(
                    color: _green,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'QR Code da UBS',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: _darkGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _darkGreen),
                    )
                  : _erro != null
                      ? _buildErro()
                      : _codigo == null
                          ? _buildSemCodigo()
                          : _buildConteudo(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _erro!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _textMuted),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _carregar,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSemCodigo() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_2, size: 64, color: _cardSageBorder),
            const SizedBox(height: 12),
            const Text(
              'Esta unidade ainda não possui um código público.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Atualize os dados da unidade no painel para gerar o código.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _textMuted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _carregar,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Atualizar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConteudo() {
    final codigo = _codigo!;
    final link = _link!;
    final bairro = _dados?['bairro']?.toString().trim() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _cardSage,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _cardSageBorder.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: _darkGreen.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    _nome,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: _darkGreen,
                    ),
                  ),
                  if (bairro.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      bairro,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _textMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _cardSage, width: 1.2),
                    ),
                    child: QrImageView(
                      data: link,
                      size: 230,
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: _darkGreen,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: _darkGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _infoGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(
                      codigo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _darkGreen,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _infoGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: _darkGreen, size: 21),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'O paciente escaneia este QR Code no app GuiaUBS para '
                    'vincular a unidade como referência. Também é possível '
                    'informar o código manualmente.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: _darkGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _sharing ? null : _compartilharQr,
            icon: _sharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.share_outlined, size: 19),
            label: Text(_sharing ? 'Preparando...' : 'Compartilhar QR Code'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _green.withValues(alpha: 0.6),
              disabledForegroundColor: Colors.white,
              elevation: 2,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              textStyle: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _copiarLink,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar link'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _darkGreen,
              side: const BorderSide(color: _green, width: 1.3),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
