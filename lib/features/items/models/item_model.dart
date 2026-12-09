class Item {
  final String id;
  final String name;
  final int price;
  final String description;
  final String category;
  final String? image;
  final String seller;
  int likes;
  int dislikes;
  final bool isOwner;

  Item({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.category,
    this.image,
    required this.seller,
    this.likes = 0,
    this.dislikes = 0,
    this.isOwner = false,
  });

  factory Item.fromJson(Map<String, dynamic> json) {
    final fields = json.containsKey('fields') ? json['fields'] as Map<String, dynamic> : json;
    return Item(
      id: (json['id'] ?? json['pk'] ?? '').toString(),
      name: fields['name'] ?? '',
      price: (fields['price'] is int)
          ? fields['price']
          : int.tryParse(fields['price']?.toString() ?? '0') ?? 0,
      description: fields['description'] ?? '',
      category: fields['category'] ?? 'Others',
      image: fields['image'],
      seller: (fields['seller_username'] ?? fields['seller'] ?? fields['user'] ?? 'unknown').toString(),
      likes: int.tryParse((fields['like_count'] ?? fields['likes_count'] ?? fields['likes'] ?? 0).toString()) ?? 0,
      dislikes: int.tryParse((fields['dislike_count'] ?? fields['dislikes_count'] ?? fields['dislikes'] ?? 0).toString()) ?? 0,
      isOwner: fields['is_owner'] == true,
    );
  }
}