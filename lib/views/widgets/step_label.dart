import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Piccola etichetta "PASSO 2 DI 3" sopra i titoli.
class StepLabel extends StatelessWidget {
  final int corrente;
  final int totale;

  const StepLabel({super.key, required this.corrente, required this.totale});

  @override
  Widget build(BuildContext context) {
    return Text(
      'PASSO $corrente DI $totale',
      style: const TextStyle(
        color: AppColors.oliva,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    );
  }
}
