class Coffee {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final double rating;
  final String category;

  Coffee({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.rating,
    required this.category,
  });

  // Firestore سے ڈیٹا لینے کے لیے
  factory Coffee.fromFirestore(Map<String, dynamic> data, String id) {
    String imgUrl = data['imageUrl'] ?? '';
    if (imgUrl.contains('photo-1510707577719-ee7c000f7b0c') || imgUrl.isEmpty) {
      imgUrl = 'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500&q=80';
    }
    return Coffee(
      id: id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      imageUrl: imgUrl,
      rating: (data['rating'] ?? 0.0).toDouble(),
      category: data['category'] ?? 'Espresso',
    );
  }

  // Firestore میں ڈیٹا بھیجنے کے لیے
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'rating': rating,
      'category': category,
    };
  }
}
