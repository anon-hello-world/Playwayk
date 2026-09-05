import 'package:flutter/material.dart';

class PlaywaykWordmark extends StatelessWidget {
  const PlaywaykWordmark({super.key, this.fontSize = 20});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Playwayk',
      excludeSemantics: true,
      child: Text(
        'Playwayk',
        style: TextStyle(
          color: Colors.white,
          fontFamily: 'Poppins',
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.8,
          height: 1,
        ),
      ),
    );
  }
}
