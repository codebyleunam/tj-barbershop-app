# Barber Booking

App Flutter per prenotare un appuntamento dal barbiere.

Flusso: Benvenuto -> Registrazione cliente -> Scelta servizio -> Calendario e orario.

## Avvio (la prima volta)

```
flutter create .
flutter pub get
flutter run -d chrome
```

`flutter create .` genera le cartelle di piattaforma (android, ios, web, linux...)
senza toccare `lib/`. Se crea `test/widget_test.dart`, eliminalo.

## Struttura

```
lib/
  main.dart
  assets/                 immagini
  controllers/            calendar_manager.dart
  models/
    client/               client_model.dart
    booking/              orario_slot.dart, servizio_service.dart
  theme/                  app_theme.dart (colori e stile)
  views/                  onboarding, client, servizio, calendario
    widgets/              app_background, responsive_body, step_label, primary_button
```
