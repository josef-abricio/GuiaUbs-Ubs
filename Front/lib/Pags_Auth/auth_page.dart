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
  final _registerFormKey = GlobalKey<FormState>();

  final _loginEmail = TextEditingController();
  final _loginSenha = TextEditingController();

  final _regNome = TextEditingController();
  final _regBairro = TextEditingController();
  final _regEndereco = TextEditingController();
  final _regTelefone = TextEditingController();
  final _regHorario = TextEditingController();
  final _regEmail = TextEditingController();
  final _regSenha = TextEditingController();
  final _regConfirmar = TextEditingController();

  final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  int _tabIndex = 0;
  bool _loginBusy = false;
  bool _registerBusy = false;
  bool _loginSenhaVisivel = false;
  bool _regSenhaVisivel = false;
  bool _regConfirmarVisivel = false;
  String? _loginError;
  String? _registerError;

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginSenha.dispose();
    _regNome.dispose();
    _regBairro.dispose();
    _regEndereco.dispose();
    _regTelefone.dispose();
    _regHorario.dispose();
    _regEmail.dispose();
    _regSenha.dispose();
    _regConfirmar.dispose();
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

  String? _obrigatorio(String? value, String mensagem, {int? max}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return mensagem;
    if (max != null && text.length > max) {
      return 'Máximo de $max caracteres.';
    }
    return null;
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

  String? _validarSenhaCadastro(String? value) {
    if (value == null || value.isEmpty) return 'Crie uma senha.';
    if (value.length < 6) return 'A senha deve ter pelo menos 6 caracteres.';
    return null;
  }

  String? _validarConfirmacao(String? value) {
    if (value == null || value.isEmpty) return 'Confirme a senha.';
    if (value != _regSenha.text) return 'As senhas não coincidem.';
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

  Future<void> _cadastrar() async {
    if (_registerBusy) return;
    if (!(_registerFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _registerBusy = true;
      _registerError = null;
    });

    try {
      final data = await ApiService.register(
        nome: _regNome.text.trim(),
        bairro: _regBairro.text.trim(),
        endereco: _regEndereco.text.trim(),
        telefone: _regTelefone.text.trim(),
        horarioFuncionamento: _regHorario.text.trim(),
        email: _regEmail.text.trim(),
        senha: _regSenha.text,
      );
      if (!mounted) return;
      UbsSession.set(data);
      Navigator.of(
        context,
      ).pushReplacement(greenTransitionRoute(const LoadingPage()));
    } catch (error) {
      if (mounted) {
        setState(() => _registerError = _friendlyError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _registerBusy = false);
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
                  _buildLogo(),
                  const SizedBox(height: 10),
                  const Text(
                    'GuiaUBS',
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
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AuthColors.cardSageBorder.withValues(
                          alpha: 0.25,
                        ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AuthColors.green.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildTabs(),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _tabIndex == 0
                              ? KeyedSubtree(
                                  key: const ValueKey('login'),
                                  child: _buildLoginForm(),
                                )
                              : KeyedSubtree(
                                  key: const ValueKey('cadastro'),
                                  child: _buildRegisterForm(),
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
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AuthColors.green,
        shape: BoxShape.circle,
        border: Border.all(color: AuthColors.gold, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: AuthColors.green.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(
        Icons.local_hospital_rounded,
        color: Colors.white,
        size: 38,
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AuthColors.fieldFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tabButton(
              label: 'Entrar',
              selected: _tabIndex == 0,
              onTap: () => setState(() {
                _tabIndex = 0;
                _loginError = null;
              }),
            ),
          ),
          Expanded(
            child: _tabButton(
              label: 'Cadastrar-se',
              selected: _tabIndex == 1,
              onTap: () => setState(() {
                _tabIndex = 1;
                _registerError = null;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AuthColors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AuthColors.textMuted,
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
            'Acesse sua UBS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AuthColors.darkGreen,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Use o e-mail e a senha cadastrados na unidade.',
            style: TextStyle(fontSize: 13, color: AuthColors.textMuted),
          ),
          const SizedBox(height: 16),
          _label('E-mail'),
          TextFormField(
            controller: _loginEmail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: _validarEmail,
            style: _fieldStyle,
            decoration: _decoration(
              'seuemail@ubs.com',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          _label('Senha'),
          TextFormField(
            controller: _loginSenha,
            obscureText: !_loginSenhaVisivel,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _entrar(),
            validator: _validarSenhaLogin,
            style: _fieldStyle,
            decoration: _decoration(
              'Sua senha',
              icon: Icons.lock_outline_rounded,
              suffix: _passwordToggle(
                visible: _loginSenhaVisivel,
                onPressed: () =>
                    setState(() => _loginSenhaVisivel = !_loginSenhaVisivel),
              ),
            ),
          ),
          if (_loginError != null) ...[
            const SizedBox(height: 14),
            _errorBox(_loginError!),
          ],
          const SizedBox(height: 22),
          _primaryButton(label: 'Entrar', busy: _loginBusy, onPressed: _entrar),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: Divider(color: AuthColors.fieldBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Ainda não tem cadastro?',
                  style: TextStyle(
                    fontSize: 12,
                    color: AuthColors.textMuted.withValues(alpha: 0.9),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: AuthColors.fieldBorder)),
            ],
          ),
          TextButton(
            onPressed: () => setState(() {
              _tabIndex = 1;
              _loginError = null;
            }),
            child: const Text(
              'Cadastre sua UBS',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AuthColors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cadastre sua UBS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AuthColors.darkGreen,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Preencha os dados da unidade. Você entrará automaticamente após o cadastro.',
            style: TextStyle(fontSize: 13, color: AuthColors.textMuted),
          ),
          const SizedBox(height: 16),
          _label('Nome da UBS'),
          TextFormField(
            controller: _regNome,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                _obrigatorio(value, 'Informe o nome da UBS.', max: 120),
            style: _fieldStyle,
            decoration: _decoration(
              'Ex.: UBS Centro',
              icon: Icons.local_hospital_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _label('Bairro'),
          TextFormField(
            controller: _regBairro,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                _obrigatorio(value, 'Informe o bairro.', max: 130),
            style: _fieldStyle,
            decoration: _decoration(
              'Bairro da unidade',
              icon: Icons.location_city_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _label('Endereço'),
          TextFormField(
            controller: _regEndereco,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                _obrigatorio(value, 'Informe o endereço.', max: 255),
            style: _fieldStyle,
            decoration: _decoration(
              'Rua, número e complemento',
              icon: Icons.place_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _label('Telefone'),
          TextFormField(
            controller: _regTelefone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                _obrigatorio(value, 'Informe o telefone.', max: 30),
            style: _fieldStyle,
            decoration: _decoration(
              '(00) 00000-0000',
              icon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _label('Horário de funcionamento'),
          TextFormField(
            controller: _regHorario,
            textInputAction: TextInputAction.next,
            validator: (value) => _obrigatorio(
              value,
              'Informe o horário de funcionamento.',
              max: 120,
            ),
            style: _fieldStyle,
            decoration: _decoration(
              'Ex.: Seg a Sex, 7h às 17h',
              icon: Icons.schedule_outlined,
            ),
          ),
          const SizedBox(height: 14),
          _label('E-mail'),
          TextFormField(
            controller: _regEmail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newUsername],
            validator: _validarEmail,
            style: _fieldStyle,
            decoration: _decoration(
              'email da unidade',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          _label('Senha'),
          TextFormField(
            controller: _regSenha,
            obscureText: !_regSenhaVisivel,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            validator: _validarSenhaCadastro,
            style: _fieldStyle,
            decoration: _decoration(
              'Mínimo de 6 caracteres',
              icon: Icons.lock_outline_rounded,
              suffix: _passwordToggle(
                visible: _regSenhaVisivel,
                onPressed: () =>
                    setState(() => _regSenhaVisivel = !_regSenhaVisivel),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _label('Confirmar senha'),
          TextFormField(
            controller: _regConfirmar,
            obscureText: !_regConfirmarVisivel,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _cadastrar(),
            validator: _validarConfirmacao,
            style: _fieldStyle,
            decoration: _decoration(
              'Repita a senha',
              icon: Icons.lock_outline_rounded,
              suffix: _passwordToggle(
                visible: _regConfirmarVisivel,
                onPressed: () => setState(
                  () => _regConfirmarVisivel = !_regConfirmarVisivel,
                ),
              ),
            ),
          ),
          if (_registerError != null) ...[
            const SizedBox(height: 14),
            _errorBox(_registerError!),
          ],
          const SizedBox(height: 22),
          _primaryButton(
            label: 'Cadastrar UBS',
            busy: _registerBusy,
            onPressed: _cadastrar,
          ),
          const SizedBox(height: 12),
          const Text(
            'Os dados ficam disponíveis para os pacientes no aplicativo.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AuthColors.textMuted),
          ),
        ],
      ),
    );
  }

  static const TextStyle _fieldStyle = TextStyle(
    fontSize: 14.5,
    color: Color(0xFF253024),
  );

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AuthColors.darkGreen,
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(
    String hint, {
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AuthColors.hint, fontSize: 14),
      prefixIcon: Icon(icon, color: AuthColors.iconGreen, size: 21),
      suffixIcon: suffix,
      filled: true,
      fillColor: AuthColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: border(Colors.transparent, 0),
      enabledBorder: border(AuthColors.fieldBorder),
      focusedBorder: border(AuthColors.green, 1.4),
      errorBorder: border(AuthColors.errorText, 1.2),
      focusedErrorBorder: border(AuthColors.errorText, 1.4),
    );
  }

  Widget _passwordToggle({
    required bool visible,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: visible ? 'Ocultar senha' : 'Mostrar senha',
      icon: Icon(
        visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: AuthColors.iconGreen,
        size: 21,
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AuthColors.errorBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AuthColors.errorText,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AuthColors.errorText, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required bool busy,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AuthColors.green,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AuthColors.green.withValues(alpha: 0.55),
        disabledForegroundColor: Colors.white70,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            )
          : Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
    );
  }
}
