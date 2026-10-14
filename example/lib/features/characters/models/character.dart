/// Rick and Morty character: https://rickandmortyapi.com/api/character
final class Character {
  const Character({required this.id, required this.name, required this.status});

  factory Character.fromJson(Map<String, Object?> json) {
    return Character(
      id: json['id']! as int,
      name: json['name']! as String,
      status: json['status']! as String,
    );
  }

  final int id;
  final String name;
  final String status;

  @override
  String toString() => 'Character(#$id, $name, $status)';
}
