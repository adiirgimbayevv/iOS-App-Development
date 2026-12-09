class AppUser {
  final String fullName;
  final String email;
  final String role;
  final String password;

  const AppUser({
    required this.fullName,
    required this.email,
    required this.role,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'role': role,
        'password': password,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'Customer',
      password: json['password'] as String? ?? '',
    );
  }
}

class Product {
  final String id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String imageUrl;
  final List<String> images;
  final double rating;
  final int reviewCount;
  final String date;

  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.imageUrl,
    this.images = const [],
    this.rating = 4.5,
    this.reviewCount = 0,
    this.date = 'In Stock',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'description': description,
        'category': category,
        'imageUrl': imageUrl,
        'images': images,
        'rating': rating,
        'reviewCount': reviewCount,
        'date': date,
      };

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawImages = (json['images'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((url) => url.isNotEmpty)
            .toList() ??
        [];
    final thumb = json['imageUrl']?.toString() ??
        json['thumbnail']?.toString() ??
        json['image']?.toString() ??
        (rawImages.isNotEmpty ? rawImages.first : '');
    final gallery = rawImages.isNotEmpty ? rawImages : [thumb];
    final ratingRaw = json['rating'];
    final reviews = json['reviews'] as List<dynamic>?;

    return Product(
      id: (json['id'] ?? '').toString(),
      title: json['title']?.toString() ?? 'No Title',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString() ?? 'No description available.',
      category: json['category']?.toString() ?? 'Sports',
      imageUrl: thumb,
      images: gallery,
      rating: ratingRaw is Map
          ? (ratingRaw['rate'] as num?)?.toDouble() ?? 0.0
          : (ratingRaw as num?)?.toDouble() ?? 0.0,
      reviewCount: ratingRaw is Map
          ? (ratingRaw['count'] as num?)?.toInt() ?? 0
          : (json['reviewCount'] as num?)?.toInt() ?? (reviews?.length ?? 0),
      date: json['date']?.toString() ??
          json['availabilityStatus']?.toString() ??
          'In Stock',
    );
  }
}

class NoteItem {
  final String id;
  final String title;
  final String dateText;
  final bool isCompleted;

  const NoteItem({
    required this.id,
    required this.title,
    required this.dateText,
    this.isCompleted = false,
  });

  NoteItem copyWith({
    String? id,
    String? title,
    String? dateText,
    bool? isCompleted,
  }) {
    return NoteItem(
      id: id ?? this.id,
      title: title ?? this.title,
      dateText: dateText ?? this.dateText,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateText': dateText,
        'isCompleted': isCompleted,
      };

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    return NoteItem(
      id: (json['id'] ?? '').toString(),
      title: json['title']?.toString() ?? '',
      dateText: json['dateText']?.toString() ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}

class PhotoDiaryEntry {
  final String id;
  final String imagePath;
  final String caption;
  final double latitude;
  final double longitude;
  final double accuracy;
  final String timestamp;

  const PhotoDiaryEntry({
    required this.id,
    required this.imagePath,
    required this.caption,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'caption': caption,
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'timestamp': timestamp,
      };

  factory PhotoDiaryEntry.fromJson(Map<String, dynamic> json) {
    return PhotoDiaryEntry(
      id: (json['id'] ?? '').toString(),
      imagePath: json['imagePath']?.toString() ?? '',
      caption: json['caption']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      timestamp: json['timestamp']?.toString() ?? '',
    );
  }
}
