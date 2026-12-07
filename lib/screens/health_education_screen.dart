
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/health_article.dart';
import '../providers/health_article_provider.dart';

const Color _flowTimeRed = Color(0xFFDC2626);

class HealthEducationScreen extends ConsumerWidget {
  const HealthEducationScreen({super.key});

  IconData _getCategoryIcon(String category) {
    final value = category.toLowerCase();

    if (value.contains('obat') || value.contains('pengobatan')) {
      return Icons.medication_outlined;
    } else if (value.contains('pencegahan')) {
      return Icons.health_and_safety_outlined;
    } else if (value.contains('pola hidup')) {
      return Icons.favorite_outline;
    } else if (value.contains('jadwal')) {
      return Icons.alarm_outlined;
    }

    return Icons.menu_book_outlined;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(healthArticlesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Health Education'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _flowTimeRed,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: Colors.white,
                  size: 34,
                ),
                SizedBox(height: 12),
                Text(
                  'Belajar Menjaga Kesehatan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Baca berbagai materi kesehatan yang dapat '
                      'membantu meningkatkan pengetahuan dan '
                      'kesadaran dalam menjaga kesehatan.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Materi Edukasi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),

          const SizedBox(height: 12),

          articlesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(
                  color: _flowTimeRed,
                ),
              ),
            ),

            error: (error, stackTrace) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: _flowTimeRed,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tidak dapat memuat artikel',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Periksa koneksi internet atau koneksi '
                        'ke server, kemudian coba kembali.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      ref.invalidate(healthArticlesProvider);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _flowTimeRed,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            data: (articles) {
              if (articles.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 42,
                        color: Color(0xFF94A3B8),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada artikel',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Materi edukasi akan ditampilkan '
                            'setelah admin menerbitkan artikel.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: articles.map((article) {
                  return _buildArticleCard(
                    context,
                    article,
                    _getCategoryIcon(article.category),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 8),

          const Text(
            'Catatan: Materi ini bersifat edukatif dan bukan '
                'pengganti diagnosis, resep, atau konsultasi '
                'tenaga kesehatan.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleCard(
      BuildContext context,
      HealthArticle article,
      IconData icon,
      ) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: _flowTimeRed,
          ),
        ),
        title: Text(
          article.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${article.category}\n${article.summary}',
            style: const TextStyle(height: 1.4),
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ArticleDetailScreen(
                article: article,
              ),
            ),
          );
        },
      ),
    );
  }
}

class ArticleDetailScreen extends StatelessWidget {
  final HealthArticle article;

  const ArticleDetailScreen({
    super.key,
    required this.article,
  });

  @override
  Widget build(BuildContext context) {
    final paragraphs = article.content
        .split(RegExp(r'\r?\n'))
        .map((text) => text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Materi Kesehatan'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (article.imageUrl != null &&
              article.imageUrl!.trim().isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                article.imageUrl!,
                width: double.infinity,
                height: 190,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const SizedBox.shrink();
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          const Icon(
            Icons.menu_book_outlined,
            color: _flowTimeRed,
            size: 48,
          ),

          const SizedBox(height: 16),

          Text(
            article.category,
            style: const TextStyle(
              color: _flowTimeRed,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            article.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            article.summary,
            style: const TextStyle(
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),

          const SizedBox(height: 24),

          const Divider(),

          const SizedBox(height: 12),

          ...paragraphs.map(
                (paragraph) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.circle,
                    size: 9,
                    color: _flowTimeRed,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      paragraph,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.7,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Catatan: Informasi ini bersifat edukatif. '
                'Konsultasikan kondisi kesehatan kepada tenaga '
                'kesehatan yang berwenang.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
