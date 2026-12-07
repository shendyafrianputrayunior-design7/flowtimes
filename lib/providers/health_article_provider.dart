
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/health_article.dart';
import '../services/health_article_service.dart';

final healthArticleServiceProvider =
Provider<HealthArticleService>((ref) {
  return HealthArticleService();
});

final healthArticlesProvider =
FutureProvider<List<HealthArticle>>((ref) {
  return ref.watch(healthArticleServiceProvider).getArticles();
});
