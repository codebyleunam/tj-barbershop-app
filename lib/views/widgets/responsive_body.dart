import 'package:flutter/material.dart';

/// Centra il contenuto e ne limita la larghezza.
/// Su telefono occupa tutto lo schermo; su tablet, web e desktop resta
/// in una colonna leggibile al centro.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveBody({super.key, required this.child, this.maxWidth = 560});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
