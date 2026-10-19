/// DummyJSON product: https://dummyjson.com/products
final class Product {
  const Product({required this.id, required this.title, required this.price});

  factory Product.fromJson(Map<String, Object?> json) {
    return Product(
      id: json['id']! as int,
      title: json['title']! as String,
      price: (json['price']! as num).toDouble(),
    );
  }

  final int id;
  final String title;
  final double price;

  @override
  String toString() => 'Product(#$id, $title, $price)';
}
