/// JSONPlaceholder post: https://jsonplaceholder.typicode.com/posts/1
final class PlaceholderPost {
  const PlaceholderPost({
    required this.id,
    required this.title,
    required this.userId,
  });

  factory PlaceholderPost.fromJson(Map<String, Object?> json) {
    return PlaceholderPost(
      id: json['id']! as int,
      title: json['title']! as String,
      userId: json['userId']! as int,
    );
  }

  final int id;
  final String title;
  final int userId;

  @override
  String toString() {
    return 'PlaceholderPost(#$id, userId: $userId, $title)';
  }
}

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
