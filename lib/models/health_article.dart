
import 'package:cloud_firestore/cloud_firestore.dart';

class HealthArticle {
  // ID dokumen Firestore berupa String, bukan int.
  final String id;
  final String title;
  final String category;
  final String summary;
  final String content;
  final String? imageUrl;
  final DateTime? publishedAt;

  const HealthArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.content,
    this.imageUrl,
    this.publishedAt,
  });

  factory HealthArticle.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data() ?? {};

    final timestamp = data['publishedAt'];

    return HealthArticle(
      id: document.id,
      title: data['title']?.toString() ?? '',
      category: data['category']?.toString() ?? '',
      summary: data['summary']?.toString() ?? '',
      content: data['content']?.toString() ?? '',
      imageUrl: data['imageUrl']?.toString(),
      publishedAt: timestamp is Timestamp
          ? timestamp.toDate()
          : null,
    );
  }
}
