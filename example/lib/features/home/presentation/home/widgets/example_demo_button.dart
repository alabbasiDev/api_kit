import 'package:flutter/material.dart';

final class ExampleDemoButton extends StatelessWidget {
  const ExampleDemoButton({super.key, required this.label, required this.page});

  final String label;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (BuildContext context) => page),
          );
        },
        child: Text(label),
      ),
    );
  }
}
