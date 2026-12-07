
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_article.dart';

class HealthArticleService {
  final FirebaseFirestore _firestore;

  HealthArticleService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<HealthArticle>> getArticles() async {
    try {
      final snapshot = await _firestore
          .collection('articles')
          .where('status', isEqualTo: 'published')
          .get();

      return snapshot.docs
          .map((document) => HealthArticle.fromFirestore(document))
          .toList();
    } catch (e) {
      throw Exception('Gagal mengambil artikel dari Firestore: $e');
    }
  }
}
