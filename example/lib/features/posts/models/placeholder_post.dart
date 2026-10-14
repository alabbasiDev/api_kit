/// JSONPlaceholder post: https://jsonplaceholder.typicode.com/posts/1
final class PlaceholderPost {
  const PlaceholderPost({
    required this.id,
    required this.title,
    required this.userId,
    required this.body,
  });

  factory PlaceholderPost.fromJson(Map<String, Object?> json) {
    return PlaceholderPost(
      id: json['id']! as int,
      title: json['title']! as String,
      userId: json['userId']! as int,
      body: json['body']! as String,
    );
  }

  final int id;
  final String title;
  final int userId;
  final String body;

  @override
  String toString() {
    return 'PlaceholderPost(#$id, userId: $userId, $title)';
  }
}
