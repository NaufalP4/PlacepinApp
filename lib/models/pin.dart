class Pin {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String imageUrl;
  final DateTime createdAt;

  Pin({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.imageUrl,
    required this.createdAt,
  });

  factory Pin.fromMap(Map<String, dynamic> map) {
    return Pin(
      id: map['id'],
      userId: map['user_id'],
      title: map['title'],
      description: map['description'],
      imageUrl: map['image_url'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}