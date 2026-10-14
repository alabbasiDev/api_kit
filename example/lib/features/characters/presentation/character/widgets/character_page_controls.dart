import 'package:flutter/material.dart';

final class CharacterPageControls extends StatelessWidget {
  const CharacterPageControls({
    super.key,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        FilledButton(
          onPressed: canGoPrevious ? onPrevious : null,
          child: const Text('Previous'),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: canGoNext ? onNext : null,
          child: const Text('Next'),
        ),
      ],
    );
  }
}
