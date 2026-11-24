import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/auth_service.dart';
import '../theme/app_theme.dart';
import 'admin_view.dart';
import 'widgets/app_background.dart';
import 'widgets/primary_button.dart';
import 'widgets/responsive_body.dart';

/// Accesso dell'amministratore: email e password.
class AdminLoginView extends StatefulWidget {
  const AdminLoginView({super.key});

  @override
  State<AdminLoginView> createState() => _AdminLoginViewState();
}

class _AdminLoginViewState extends State<AdminLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _nascondi = true;
  bool _restaCollegato = true;
  bool _inCorso = false;
  String? _errore;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _accedi() async {
    if (!_formKey.currentState!.validate() || _inCorso) return;

    setState(() {
      _inCorso = true;
      _errore = null;
    });

    final errore = await AuthService.accedi(
      _email.text,
      _password.text,
      restaCollegato: _restaCollegato,
    );
    if (!mounted) return;

    if (errore != null) {
      setState(() {
        _inCorso = false;
        _errore = errore;
      });
      return;
    }

    // Accesso riuscito: dice al browser di proporre di salvare email e password
    TextInput.finishAutofillContext();

    // Si apre la tabella degli appuntamenti
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AdminView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('ACCESSO BARBIERE')),
        body: ResponsiveBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Area riservata',
                      style: TextStyle(
                        color: AppColors.inchiostro,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Accedi per gestire gli appuntamenti.',
                      style: TextStyle(color: AppColors.testoSecondario),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'Inserisci un\'email valida'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: _nascondi,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _nascondi ? Icons.visibility_off : Icons.visibility,
                          ),
                          onPressed: () =>
                              setState(() => _nascondi = !_nascondi),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Inserisci la password'
                          : null,
                      onFieldSubmitted: (_) => _accedi(),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _restaCollegato,
                      onChanged: (v) =>
                          setState(() => _restaCollegato = v ?? true),
                      title: const Text('Resta collegato'),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.inchiostro,
                    ),
                    if (_errore != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errore!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          label: _inCorso ? 'Accesso in corso...' : 'Accedi',
          onPressed: _inCorso ? null : _accedi,
        ),
      ),
    );
  }
}
