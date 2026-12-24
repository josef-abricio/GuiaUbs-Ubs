import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/ubs_session.dart';
import 'auth_style.dart';
import 'loading_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginFormKey = GlobalKey<FormState>();

  final _loginEmail = TextEditingController();
  final _loginSenha = TextEditingController();

  final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  bool _loginBusy = false;
  bool _loginSenhaVisivel = false;
  String? _loginError;

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginSenha.dispose();
    super.dispose();
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');
    final conexao =
        message.contains('SocketException') ||
        message.contains('ClientException') ||
        message.contains('TimeoutException') ||
        message.contains('Failed host lookup') ||
        message.contains('Connection refused') ||
        message.contains('Connection reset') ||
        message.contains('XMLHttpRequest');
    if (conexao) {
      return 'Não foi possível conectar ao servidor. Verifique sua internet e tente novamente.';
    }
    return message;
  }

  String? _validarEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Informe o e-mail.';
    if (!_emailRegex.hasMatch(email)) return 'Informe um e-mail válido.';
    if (email.length > 150) return 'O e-mail é muito longo.';
    return null;
  }

  String? _validarSenhaLogin(String? value) {
    if (value == null || value.isEmpty) return 'Informe sua senha.';
    return null;
  }

  Future<void> _entrar() async {
    if (_loginBusy) return;
    if (!(_loginFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loginBusy = true;
      _loginError = null;
    });

    try {
      final data = await ApiService.login(
        email: _loginEmail.text.trim(),
        senha: _loginSenha.text,
      );
      if (!mounted) return;
      UbsSession.set(data);
      Navigator.of(
        context,
      ).pushReplacement(greenTransitionRoute(const LoadingPage()));
    } catch (error) {
      if (mounted) {
        setState(() => _loginError = _friendlyError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _loginBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  Image.asset(
                    'lib/IMG/logoApp.png',
                    width: 124,
                    height: 124,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo guiaubs-ubs',
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'guiaubs-ubs',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AuthColors.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sua unidade de saúde na palma da mão',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AuthColors.textMuted),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AuthColors.cardSageBorder.withValues(alpha: 0.25),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AuthColors.green.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: _buildLoginForm(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Acesse sua conta',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AuthColors.darkGreen,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Use o e-mail e a senha cadastrados pelo administrador.',
            style: TextStyle(fontSize: 13, color: AuthColors.textMuted),
          ),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'E-mail',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AuthColors.darkGreen,
              ),
            ),
          ),
          TextFormField(
            controller: _loginEmail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: _validarEmail,
            style: const TextStyle(
              fontSize: 14.5,
              color: AuthColors.darkGreen,
              fontWeight: FontWeight.w500,
            ),
            decoration: _decoration(
              'seuemail@ubs.com',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Senha',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AuthColors.darkGreen,
              ),
            ),
          ),
          TextFormField(
            controller: _loginSenha,
            obscureText: !_loginSenhaVisivel,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _entrar(),
            validator: _validarSenhaLogin,
            style: const TextStyle(
              fontSize: 14.5,
              color: AuthColors.darkGreen,
              fontWeight: FontWeight.w500,
            ),
            decoration: _decoration(
              'Sua senha',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _loginSenhaVisivel = !_loginSenhaVisivel),
                icon: Icon(
                  _loginSenhaVisivel
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AuthColors.textMuted,
                  size: 20,
                ),
              ),
            ),
          ),
          if (_loginError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AuthColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AuthColors.errorText.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AuthColors.errorText,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _loginError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AuthColors.errorText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _loginBusy ? null : _entrar,
              style: ElevatedButton.styleFrom(
                backgroundColor: AuthColors.green,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AuthColors.green.withValues(alpha: 0.65),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _loginBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Entrar',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(
    String hint, {
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AuthColors.hint, fontSize: 14),
      prefixIcon: Icon(icon, color: AuthColors.iconGreen, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AuthColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AuthColors.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AuthColors.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AuthColors.green, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AuthColors.errorText),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AuthColors.errorText, width: 1.5),
      ),
    );
  }
}
