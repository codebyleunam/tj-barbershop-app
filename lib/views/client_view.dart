import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/client_storage.dart';
import '../models/client/client_model.dart';
import '../theme/app_theme.dart';
import 'admin_login_view.dart';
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

  int _tapAdmin = 0;
  DateTime? _ultimoTapAdmin;

  // Il link "informativa privacy" dentro il testo della casella
  late final TapGestureRecognizer _linkInformativa = TapGestureRecognizer()
    ..onTap = _mostraInformativa;

  bool _privacy =
      false; // l'informativa era già stata confermata su questo dispositivo
  bool _salvato = false; // ci sono dati ricordati su questo dispositivo

  @override
  void initState() {
    super.initState();
    _caricaSalvato();
  }

  void _onTapDiscretoAdmin() {
    final ora = DateTime.now();
    if (_ultimoTapAdmin == null ||
        ora.difference(_ultimoTapAdmin!) > const Duration(milliseconds: 800)) {
      _tapAdmin = 0;
    }
    _ultimoTapAdmin = ora;
    _tapAdmin++;

    if (_tapAdmin >= 3) {
      _tapAdmin = 0;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdminLoginView()),
      );
    }
  }

  /// Se il cliente è già venuto, ricompila i campi.
  Future<void> _caricaSalvato() async {
    final c = await ClientStorage.carica();
    final privacy = await ClientStorage.privacyAccettata();
    if (!mounted || c == null) return;
    setState(() {
      _nome.text = c.nome;
      _cognome.text = c.cognome;
      _telefono.text = c.telefono;
      _privacy = privacy;
      _salvato = true;
    });
  }

  /// Cancella i dati ricordati su questo dispositivo.
  Future<void> _dimentica() async {
    await ClientStorage.dimentica();
    if (!mounted) return;
    setState(() {
      _nome.clear();
      _cognome.clear();
      _telefono.clear();
      _privacy = false;
      _salvato = false;
    });
  }

  @override
  void dispose() {
    _nome.dispose();
    _cognome.dispose();
    _telefono.dispose();
    _linkInformativa.dispose();
    super.dispose();
  }

  void _mostraInformativa() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cremaChiaro,
        title: const Text('Informativa sulla Privacy (GDPR)'),
        content: const SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectionArea(
              child: Text(
                'Ai sensi dell\'art. 13 del Regolamento (UE) 2016/679 (GDPR) e '
                'del D.Lgs. 196/2003 (come modificato dal D.Lgs. 101/2018).\n'
                'Ultimo aggiornamento: 25 novembre 2026\n\n'
                '1. Titolare del trattamento\n'
                'Jhonne Da Silva Tinari — TJ Barbershop\n'
                'Sede operativa: Viale Angelico, 229, 00195 Roma (RM), Italia\n'
                'Telefono: 375 921 8388 | E-mail: jhonne.tjbarbershop@gmail.com\n\n'
                '2. Tipologie di dati personali raccolti\n'
                '• Dati anagrafici e di contatto: nome, cognome e numero di '
                'telefono forniti volontariamente per prenotare un appuntamento '
                'presso il salone, gestire la propria prenotazione e ricevere '
                'comunicazioni operative legate al servizio.\n'
                '• Dati relativi alle prenotazioni: data, orario, servizio '
                'richiesto e storico degli appuntamenti effettuati presso '
                'TJ Barbershop.\n'
                '• Dati tecnici di funzionamento e recapito notifiche: indirizzo '
                'IP, identificativi tecnici del dispositivo (es. token per '
                'notifiche push), modello del dispositivo, versione del '
                'sistema operativo e log tecnici di errore strettamente '
                'necessari alla sicurezza, all\'invio delle comunicazioni di '
                'servizio e al corretto funzionamento dell\'applicazione.\n\n'
                '3. Finalità e base giuridica del trattamento (art. 6 GDPR)\n'
                '• Gestione degli appuntamenti e fornitura del servizio: '
                'prenotazione, modifica o cancellazione degli appuntamenti in '
                'salone e invio di conferme, aggiornamenti di stato o '
                'promemoria strettamente legati all\'appuntamento tramite '
                'notifiche push, SMS o WhatsApp, senza finalità promozionali '
                'o pubblicitarie (esecuzione di un contratto o misure '
                'precontrattuali, art. 6, par. 1, lett. b GDPR).\n'
                '• Sicurezza e manutenzione dell\'applicazione: prevenire '
                'abusi, accessi non autorizzati o malfunzionamenti tecnici e '
                'garantire la stabilità del servizio (legittimo interesse del '
                'Titolare, art. 6, par. 1, lett. f GDPR).\n'
                '• Adempimenti normativi: ottemperare a obblighi di legge, '
                'regolamenti o ordini delle autorità competenti (adempimento '
                'di un obbligo legale, art. 6, par. 1, lett. c GDPR).\n\n'
                '4. Modalità del trattamento e tempi di conservazione (art. 5 GDPR)\n'
                'Il trattamento avviene mediante strumenti informatici e '
                'telematici con misure di sicurezza adeguate a proteggere i '
                'dati da accessi non autorizzati, perdita o divulgazione. '
                'I dati anagrafici, di contatto e lo storico delle prenotazioni '
                'sono conservati per il tempo necessario a gestire gli '
                'appuntamenti e il rapporto continuativo con il cliente e, in '
                'ogni caso, vengono cancellati senza ingiustificato ritardo su '
                'richiesta dell\'utente o in caso di prolungata inattività, '
                'salvi gli eventuali obblighi di conservazione previsti dalla '
                'legge. I log tecnici di funzionamento e sicurezza sono '
                'conservati per il breve periodo strettamente necessario alla '
                'diagnostica e alla tutela dei sistemi.\n\n'
                '5. Destinatari dei dati e trasferimenti extra-UE (artt. 28 e 44-49 GDPR)\n'
                'I dati personali non vengono venduti, ceduti o diffusi a terzi '
                'per scopi commerciali o pubblicitari. Possono essere trattati '
                'esclusivamente da personale autorizzato del salone e da '
                'fornitori di servizi tecnici strettamente necessari al '
                'funzionamento dell\'app e all\'invio delle comunicazioni '
                'operative (quali servizi di hosting, database, piattaforme '
                'per notifiche push e gateway per l\'invio di messaggi SMS o '
                'WhatsApp), designati Responsabili del trattamento ai sensi '
                'dell\'art. 28 GDPR. Qualora alcuni fornitori tecnici trattino '
                'dati al di fuori dello Spazio Economico Europeo (SEE), il '
                'trasferimento avviene esclusivamente nel rispetto delle '
                'garanzie previste dagli artt. 45 e 46 GDPR (decisioni di '
                'adeguatezza o Clausole Contrattuali Standard).\n\n'
                '6. Diritti dell\'interessato (artt. 15-22 GDPR)\n'
                'In qualsiasi momento l\'utente può esercitare i diritti '
                'previsti dal GDPR: accesso (art. 15), rettifica (art. 16), '
                'cancellazione / "diritto all\'oblio" (art. 17), limitazione '
                '(art. 18), portabilità (art. 20) e opposizione ai '
                'trattamenti basati sul legittimo interesse (art. 21).\n'
                'Per esercitare i propri diritti o chiedere la cancellazione '
                'immediata dei dati è possibile scrivere a '
                'jhonne.tjbarbershop@gmail.com oppure contattare il numero '
                '375 921 8388.\n'
                'Resta fermo il diritto di proporre reclamo all\'Autorità '
                'Garante per la protezione dei dati personali '
                '(www.garanteprivacy.it, art. 77 GDPR).\n\n'
                '© 2026 TJ Barbershop — Documento informativo per TJ Barbershop App',
                style: TextStyle(fontSize: 13.5, height: 1.4),
              ),
            ),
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

  Future<void> _avanti() async {
    if (!_formKey.currentState!.validate()) return;

    final cliente = ClientModel(
      nome: _nome.text.trim(),
      cognome: _cognome.text.trim(),
      telefono: _telefono.text.trim(),
    );

    // Ricorda i dati su questo dispositivo (la casella dell'informativa è già stata validata)
    await ClientStorage.salva(cliente, privacyAccettata: true);
    if (!mounted) return;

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
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _onTapDiscretoAdmin,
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
                  ),
                  const SizedBox(height: 24),
                  const StepLabel(corrente: 1, totale: 3),
                  const SizedBox(height: 6),
                  Text(
                    _salvato ? 'Bentornato!' : 'Come ti chiami?',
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
                    key: ValueKey(_privacy),
                    initialValue: _privacy,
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
                  if (_salvato)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _dimentica,
                        child: const Text(
                          'Non sei tu? Cancella i dati salvati su questo dispositivo',
                        ),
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
