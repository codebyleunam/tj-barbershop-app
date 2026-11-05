import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/client/client_model.dart';
import '../theme/app_theme.dart';
import 'servizio_view.dart';
import 'widgets/app_background.dart';
import 'widgets/primary_button.dart';
import 'widgets/responsive_body.dart';
import 'widgets/step_label.dart';

/// PASSO 1: registrazione del cliente (nome, cognome, telefono).
class ClientView extends StatefulWidget {
  const ClientView({super.key});

  @override
  State<ClientView> createState() => _ClientViewState();
}

class _ClientViewState extends State<ClientView> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _cognome = TextEditingController();
  final _telefono = TextEditingController();

  // Il link "informativa privacy" dentro il testo della casella
  late final TapGestureRecognizer _linkInformativa = TapGestureRecognizer()
    ..onTap = _mostraInformativa;

  @override
  void dispose() {
    _nome.dispose();
    _cognome.dispose();
    _telefono.dispose();
    _linkInformativa.dispose();
    super.dispose();
  }

  // TESTO DI ESEMPIO: va sostituito con l'informativa vera,
  // completa dei dati del titolare, e fatto verificare da chi se ne intende.
  void _mostraInformativa() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: const Text('Informativa privacy'),
        content: const SingleChildScrollView(
          child: Text(
            'Titolare del trattamento: [nome e contatti del barbiere]"Jhonne Da Silva Tinari'
            'Dati raccolti: nome, cognome e numero di telefono.\n\n'
            'Finalità: gestire la tua prenotazione e contattarti '
            'in caso di variazioni.\n\n'
            'Conservazione: [indica per quanto tempo].\n\n'
            'Diritti: puoi chiedere accesso, rettifica o cancellazione '
            'dei tuoi dati scrivendo a [].',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
  }

  String? _obbligatorio(String? v, String campo) =>
      (v == null || v.trim().isEmpty) ? 'Inserisci $campo' : null;

  String? _validaTelefono(String? v) {
    final cifre = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    return cifre.length < 8 ? 'Inserisci un numero di telefono valido' : null;
  }

  void _avanti() {
    if (!_formKey.currentState!.validate()) return;

    final cliente = ClientModel(
      nome: _nome.text.trim(),
      cognome: _cognome.text.trim(),
      telefono: _telefono.text.trim(),
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ServizioView(client: cliente)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('REGISTRAZIONE')),
        body: ResponsiveBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color.fromRGBO(30, 36, 31, 0.15),
                            blurRadius: 18,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'lib/assets/barber1.png',
                          height: 110,
                          width: 110,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const CircleAvatar(
                            radius: 55,
                            child: Icon(Icons.person, size: 48),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const StepLabel(corrente: 1, totale: 3),
                  const SizedBox(height: 6),
                  const Text(
                    'Come ti chiami?',
                    style: TextStyle(
                      color: AppColors.inchiostro,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ci servono pochi dati per confermare la prenotazione.',
                    style: TextStyle(color: AppColors.testoSecondario),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _nome,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => _obbligatorio(v, 'il nome'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _cognome,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Cognome',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (v) => _obbligatorio(v, 'il cognome'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _telefono,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Telefono',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: _validaTelefono,
                    onFieldSubmitted: (_) => _avanti(),
                  ),
                  const SizedBox(height: 12),

                  // Casella di presa visione dell'informativa (non preselezionata)
                  FormField<bool>(
                    initialValue: false,
                    validator: (v) => (v ?? false)
                        ? null
                        : 'Per continuare devi confermare di aver letto l\'informativa',
                    builder: (state) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          value: state.value ?? false,
                          onChanged: (v) => state.didChange(v),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.inchiostro,
                          title: Text.rich(
                            TextSpan(
                              text: 'Ho letto l\'',
                              style: const TextStyle(
                                color: AppColors.inchiostro,
                                fontSize: 14,
                              ),
                              children: [
                                TextSpan(
                                  text: 'informativa privacy',
                                  recognizer: _linkInformativa,
                                  style: const TextStyle(
                                    decoration: TextDecoration.underline,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (state.hasError)
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              state.errorText!,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                              ),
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
        bottomNavigationBar:
            PrimaryButton(label: 'Continua', onPressed: _avanti),
      ),
    );
  }
}
