import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../state/app_data.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Log in and register. Both use the same form; registering adds a name.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false, _busy = false, _hidden = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  String? _checkEmail(String? v) =>
      _emailPattern.hasMatch(v?.trim() ?? '') ? null : context.sNow('errEmail');

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final auth = context.read<AppData>().auth;
    final email = _email.text.trim();
    await attempt(
      context,
      () => _registering
          ? auth.register(_name.text.trim(), email, _password.text)
          : auth.logIn(email, _password.text),
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _reset() async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = _checkEmail(_email.text);
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    final email = _email.text.trim();
    final ok = await attempt(
      context,
      () => context.read<AppData>().auth.resetPassword(email),
    );
    if (ok && mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.sNow('resetSent', {'email': email}))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    Widget label(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        context.s(key),
        style: context.type.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: (height * (_registering ? .3 : .4)).clamp(220, 360),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    context.art('login'),
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FocusTime',
                            style: context.type.headlineMedium!.copyWith(
                              fontSize: 40,
                              letterSpacing: -1.2,
                              color: context.onArt,
                            ),
                          ),
                          Text(
                            context.s('tagline'),
                            style: context.type.titleMedium!.copyWith(
                              fontWeight: FontWeight.w500,
                              color: context.onArt,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_registering) ...[
                        label('name'),
                        TextFormField(
                          controller: _name,
                          maxLength: 30,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(counterText: ''),
                          validator: (v) => v!.trim().isEmpty
                              ? context.sNow('needName')
                              : null,
                        ),
                        const SizedBox(height: 14),
                      ],
                      label('email'),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        validator: _checkEmail,
                      ),
                      const SizedBox(height: 14),
                      label('password'),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidden,
                        autofillHints: [
                          _registering
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidden = !_hidden),
                            icon: Icon(
                              _hidden
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) => _registering
                            ? (v!.length < 8
                                  ? context.sNow('errPassword')
                                  : null)
                            : (v!.isEmpty
                                  ? context.sNow('needPassword')
                                  : null),
                      ),
                      if (!_registering)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _reset,
                            style: TextButton.styleFrom(
                              foregroundColor: context.colors.accentText,
                            ),
                            child: Text(context.s('forgot')),
                          ),
                        )
                      else
                        const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              )
                            : TwoWords(
                                context.s('checkIn'),
                                context.s(
                                  _registering ? 'createAccount' : 'logIn',
                                ),
                              ),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () =>
                            setState(() => _registering = !_registering),
                        child: Text(
                          context.s(
                            _registering ? 'haveAccount' : 'createAccount',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
