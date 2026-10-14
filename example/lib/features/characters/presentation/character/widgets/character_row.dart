import 'package:flutter/material.dart';

import '../../../models/character.dart';

final class CharacterRow extends StatelessWidget {
  const CharacterRow({super.key, required this.character});

  final Character character;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(character.name),
        subtitle: Text('#${character.id} · ${character.status}'),
      ),
    );
  }
}
