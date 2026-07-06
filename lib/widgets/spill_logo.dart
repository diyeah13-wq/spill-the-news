import 'package:flutter/material.dart';

class SpillLogo extends StatelessWidget {
  const SpillLogo({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Text(
      'S',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w800,
        fontSize: size * 0.75,
        color: c,
        height: 1.15,
      ),
    );
  }
}
