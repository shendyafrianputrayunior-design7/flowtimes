
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../widgets/shared_widgets.dart';

const Color red50 = Color(0xFFFEF2F2);
const Color red100 = Color(0xFFFECACA);
const Color red500 = Color(0xFFEF4444);
const Color red600 = Color(0xFFDC2626);
const Color red700 = Color(0xFFB91C1C);

const Color backgroundColor = Color(0xFFF8FAFC);
const Color cardColor = Colors.white;
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF64748B);
const Color borderColor = Color(0xFFE2E8F0);

// ============================================================
// RECORDS SCREEN
// ============================================================

class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void toast(String message) {
      ref.read(toastProvider.notifier).show(message);
    }

    final tokens = ref.watch(shareTokensProvider);
    final documents = ref.watch(documentsProvider);
    final ocrResult = ref.watch(ocrProvider);
    final journal = ref.watch(journalProvider);

    // Mengelompokkan jumlah kunjungan berdasarkan fasilitas.
    final hospitals = <String, int>{};

    for (final entry in journal) {
      final facility = entry.facility.trim();
      if (facility.isEmpty) continue;

      hospitals[facility] = (hospitals[facility] ?? 0) + 1;
    }

    final hospitalEntries = hospitals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Semua catatan jurnal yang memiliki informasi relevan.
    final recentEntries = journal
        .where((entry) =>
    entry.facility.trim().isNotEmpty ||
        entry.note.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final totalVisits = journal
        .where((entry) => entry.type == 'Visit')
        .length;

    return Container(
      color: backgroundColor,
      child: Column(
        children: [
          _RecordsHeader(
            onShare: () => _showShareDialog(context, ref),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // INTRO CARD
                  _MedicalOverviewCard(
                    totalVisits: totalVisits,
                    totalDocuments: documents.length,
                    totalFacilities: hospitalEntries.length,
                  ),

                  const SizedBox(height: 22),

                  // SUMMARY
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          icon: Icons.local_hospital_outlined,
                          title: 'Facilities',
                          value: '${hospitalEntries.length}',
                          subtitle: 'Health facilities',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryCard(
                          icon: Icons.folder_copy_outlined,
                          title: 'Documents',
                          value: '${documents.length}',
                          subtitle: 'Saved records',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  // MEDICAL HISTORY
                  _SectionHeader(
                    title: 'Riwayat Kesehatan',
                    subtitle: 'Riwayat pemeriksaan dan kunjungan Anda',
                    trailing: '${recentEntries.length} records',
                  ),
                  const SizedBox(height: 12),

                  if (recentEntries.isEmpty)
                    const _EmptyState(
                      icon: Icons.history,
                      title: 'Belum ada riwayat',
                      message:
                      'Catatan dari Treatment Journal akan muncul di sini.',
                    )
                  else
                    _MedicalHistoryCard(
                      entries: recentEntries.take(5).toList(),
                    ),

                  // FACILITY SUMMARY
                  if (hospitalEntries.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const _SectionHeader(
                      title: 'Fasilitas Kesehatan',
                      subtitle: 'Tempat Anda melakukan pemeriksaan',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: hospitalEntries.length,
                        separatorBuilder: (_, _) =>
                        const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final hospital = hospitalEntries[index];

                          return _FacilityCard(
                            name: hospital.key,
                            visits: hospital.value,
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 26),

                  // LABORATORY
                  const _SectionHeader(
                    title: 'Hasil Laboratorium',
                    subtitle: 'Simpan informasi hasil pemeriksaan',
                  ),
                  const SizedBox(height: 12),
                  _OcrImportCard(ocrResult: ocrResult),

                  const SizedBox(height: 26),

                  // DOCUMENTS
                  _SectionHeader(
                    title: 'Dokumen Medis',
                    subtitle: 'Dokumen kesehatan yang tersimpan',
                    trailing: '${documents.length} files',
                  ),
                  const SizedBox(height: 12),

                  if (documents.isEmpty)
                    const _EmptyState(
                      icon: Icons.folder_open_outlined,
                      title: 'Belum ada dokumen',
                      message:
                      'Hasil laboratorium yang disimpan akan muncul di sini.',
                    )
                  else
                    ...documents.map(
                          (document) => _DocumentCard(
                        document: document,
                        onToast: toast,
                      ),
                    ),

                  const SizedBox(height: 26),

                  // SHARE ACCESS
                  _SectionHeader(
                    title: 'Share Access',
                    subtitle: 'Kelola akses dokter ke rekam medis Anda',
                    trailing: '${tokens.length} tokens',
                  ),
                  const SizedBox(height: 12),

                  _ShareAccessCard(
                    tokens: tokens,
                    onToast: toast,
                    onGenerate: () => _showShareDialog(context, ref),
                    onRevoke: (token) async {
                      final confirmed = await _confirmAction(
                        context,
                        title: 'Cabut Token?',
                        message:
                        'Token ini tidak dapat digunakan lagi setelah dicabut.',
                        confirmLabel: 'Cabut Token',
                      );

                      if (!confirmed || !context.mounted) return;

                      try {
                        await ref
                            .read(shareTokensProvider.notifier)
                            .revoke(token);

                        toast('Token berhasil dicabut');
                      } catch (_) {
                        toast('Gagal mencabut token');
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HEADER
// ============================================================

class _RecordsHeader extends StatelessWidget {
  final VoidCallback onShare;

  const _RecordsHeader({required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Medical Records',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: textPrimary,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your health information in one place',
                  style: TextStyle(
                    fontSize: 12,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: red50,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onShare,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                width: 46,
                height: 46,
                child: Icon(
                  Icons.share_outlined,
                  color: red600,
                  size: 21,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OVERVIEW CARD
// ============================================================

class _MedicalOverviewCard extends StatelessWidget {
  final int totalVisits;
  final int totalDocuments;
  final int totalFacilities;

  const _MedicalOverviewCard({
    required this.totalVisits,
    required this.totalDocuments,
    required this.totalFacilities,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: red600.withOpacity(0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.health_and_safety_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.verified_user_outlined,
                color: Colors.white70,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Your Health Records',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Keep your medical history organized and accessible.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _OverviewValue(
                value: '$totalVisits',
                label: 'Visits',
              ),
              _OverviewValue(
                value: '$totalFacilities',
                label: 'Facilities',
              ),
              _OverviewValue(
                value: '$totalDocuments',
                label: 'Documents',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewValue extends StatelessWidget {
  final String value;
  final String label;

  const _OverviewValue({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SUMMARY CARD
// ============================================================

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  const _SummaryCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: red600, size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SECTION HEADER
// ============================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? trailing;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              trailing!,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: red600,
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: red500),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MEDICAL HISTORY
// ============================================================

class _MedicalHistoryCard extends StatelessWidget {
  final List<dynamic> entries;

  const _MedicalHistoryCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            _HistoryItem(entry: entries[i]),
            if (i != entries.length - 1)
              const Divider(
                height: 22,
                color: borderColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final dynamic entry;

  const _HistoryItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isVisit = entry.type == 'Visit';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: red50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isVisit ? Icons.medical_services_outlined : Icons.medical_information_outlined,
            color: red600,
            size: 19,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${entry.facility} · ${entry.person}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: textSecondary,
                ),
              ),
              if (entry.note.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  entry.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 5),
              Text(
                '${entry.type} · ${entry.date}',
                style: const TextStyle(
                  fontSize: 10,
                  color: red600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// FACILITY CARD
// ============================================================

class _FacilityCard extends StatelessWidget {
  final String name;
  final int visits;

  const _FacilityCard({
    required this.name,
    required this.visits,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.local_hospital_outlined,
            color: red600,
            size: 20,
          ),
          const Spacer(),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$visits visits',
            style: const TextStyle(
              fontSize: 10,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SHARE ACCESS CARD
// ============================================================

class _ShareAccessCard extends StatelessWidget {
  final List<dynamic> tokens;
  final void Function(String message) onToast;
  final VoidCallback onGenerate;
  final Future<void> Function(String token) onRevoke;

  const _ShareAccessCard({
    required this.tokens,
    required this.onToast,
    required this.onGenerate,
    required this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: red50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.share_outlined,
                  color: red600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Share with Doctor',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Generate a temporary access token.',
                      style: TextStyle(
                        fontSize: 10,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onGenerate,
              icon: const Icon(Icons.add_link, size: 17),
              label: const Text('Generate Access Token'),
              style: ElevatedButton.styleFrom(
                backgroundColor: red600,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (tokens.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Your access tokens',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...tokens.map(
                  (token) => Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: token.isExpired ? backgroundColor : red50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: token.isExpired ? borderColor : red100,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            token.doctorName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            token.isExpired ? 'Expired' : 'Active',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: token.isExpired
                                  ? textSecondary
                                  : Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy token',
                      onPressed: () async {
                        try {
                          await Clipboard.setData(
                            ClipboardData(text: token.token),
                          );
                          onToast('Token berhasil disalin');
                        } catch (_) {
                          onToast('Gagal menyalin token');
                        }
                      },
                      icon: const Icon(
                        Icons.copy_outlined,
                        size: 18,
                        color: textSecondary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Revoke token',
                      onPressed: () => onRevoke(token.token),
                      icon: const Icon(
                        Icons.close,
                        size: 19,
                        color: red600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// SHARE DIALOG
// ============================================================

void _showShareDialog(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ShareEntrySheet(
      onGenerate: (doctorName) {
        return ref.read(shareTokensProvider.notifier).generate(doctorName);
      },
      onToast: (message) {
        ref.read(toastProvider.notifier).show(message);
      },
    ),
  );
}

Future<bool> _confirmAction(
    BuildContext context, {
      required String title,
      required String message,
      required String confirmLabel,
    }) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(
            confirmLabel,
            style: const TextStyle(color: red600),
          ),
        ),
      ],
    ),
  );

  return result ?? false;
}

// ============================================================
// SHARE ENTRY SHEET
// ============================================================

class _ShareEntrySheet extends StatefulWidget {
  final Future<dynamic> Function(String doctorName) onGenerate;
  final void Function(String message) onToast;

  const _ShareEntrySheet({
    required this.onGenerate,
    required this.onToast,
  });

  @override
  State<_ShareEntrySheet> createState() => _ShareEntrySheetState();
}

class _ShareEntrySheetState extends State<_ShareEntrySheet> {
  late final TextEditingController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generateToken() async {
    if (_isLoading) return;

    final doctorName = _controller.text.trim();

    if (doctorName.isEmpty) {
      widget.onToast('Nama dokter wajib diisi');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dynamic token = await widget.onGenerate(doctorName);

      if (!mounted) return;

      if (token == null) {
        widget.onToast('Token gagal dibuat. Silakan coba lagi.');
        return;
      }

      final tokenValue = token.token.toString();

      await Clipboard.setData(
        ClipboardData(text: tokenValue),
      );

      if (!mounted) return;

      Navigator.of(context).pop();
      widget.onToast('Token berhasil disalin — berlaku 24 jam');
    } catch (error) {
      debugPrint('Generate Share Token error: $error');

      if (mounted) {
        widget.onToast(
          'Gagal membuat token. Periksa koneksi dan coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Share Medical Records',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Enter the doctor name to generate a temporary access token.',
                style: TextStyle(
                  fontSize: 12,
                  color: textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Doctor Name',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                cursorColor: red600,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Example: Dr. Andi',
                  filled: true,
                  fillColor: backgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: red600,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _generateToken,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red600,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: red100,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Generate and Copy Token',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DOCUMENT CARD
// ============================================================

class _DocumentCard extends StatelessWidget {
  final MedicalDocument document;
  final void Function(String message) onToast;

  const _DocumentCard({
    required this.document,
    required this.onToast,
  });

  Future<void> _openDocument(BuildContext context) async {
    final url = document.downloadUrl?.trim();

    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);

      if (uri == null ||
          (!uri.isScheme('http') && !uri.isScheme('https'))) {
        onToast('Tautan dokumen tidak valid');
        return;
      }

      try {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!opened) {
          onToast('Dokumen tidak dapat dibuka');
        }
      } catch (error) {
        debugPrint('Open document error: $error');
        onToast('Terjadi kesalahan saat membuka dokumen');
      }

      return;
    }

    final text = document.ocrText?.trim();

    if (text != null && text.isNotEmpty) {
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            document.name,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await Clipboard.setData(
                    ClipboardData(text: text),
                  );

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }

                  onToast('Teks berhasil disalin');
                } catch (_) {
                  onToast('Gagal menyalin teks');
                }
              },
              child: const Text('Copy Text'),
            ),
          ],
        ),
      );

      return;
    }

    onToast('File dokumen belum tersedia');
  }

  @override
  Widget build(BuildContext context) {
    final hasUrl =
        document.downloadUrl?.trim().isNotEmpty ?? false;
    final hasText =
        document.ocrText?.trim().isNotEmpty ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: red50,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              document.icon,
              color: red600,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  document.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: textSecondary,
                  ),
                ),
                if (hasText)
                  const Text(
                    'Text available',
                    style: TextStyle(
                      fontSize: 10,
                      color: red600,
                    ),
                  ),
                if (hasUrl)
                  const Text(
                    'File available',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.green,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _openDocument(context),
            icon: Icon(
              hasUrl
                  ? Icons.open_in_new
                  : Icons.visibility_outlined,
              color: red600,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LABORATORY INPUT CARD
// ============================================================

class _OcrImportCard extends ConsumerStatefulWidget {
  final String? ocrResult;

  const _OcrImportCard({required this.ocrResult});

  @override
  ConsumerState<_OcrImportCard> createState() =>
      _OcrImportCardState();
}

class _OcrImportCardState extends ConsumerState<_OcrImportCard> {
  bool _isSaving = false;
  bool _isOpening = false;

  Future<void> _runOcr() async {
    if (_isOpening) return;

    setState(() => _isOpening = true);

    try {
      final result = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        builder: (_) => const _OcrEntrySheet(),
      );

      if (!mounted || result == null || result.trim().isEmpty) {
        return;
      }

      ref.read(ocrProvider.notifier).setResult(result.trim());
    } catch (error) {
      debugPrint('Open laboratory input error: $error');

      if (mounted) {
        ref
            .read(toastProvider.notifier)
            .show('Gagal membuka input hasil laboratorium');
      }
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  Future<void> _saveResult() async {
    if (_isSaving) return;

    final result = widget.ocrResult?.trim();

    if (result == null || result.isEmpty) {
      ref
          .read(toastProvider.notifier)
          .show('Teks hasil laboratorium masih kosong');
      return;
    }

    setState(() => _isSaving = true);

    final now = DateTime.now();

    try {
      await ref
          .read(documentsProvider.notifier)
          .addOcrDocument(
        MedicalDocument(
          id: now.microsecondsSinceEpoch.toString(),
          icon: Icons.science,
          name:
          'Hasil Laboratorium ${now.day}/${now.month}/${now.year}',
          source: 'Input Manual',
          ocrText: result,
          mimeType: 'text/plain',
          createdAt: now,
        ),
      );

      if (!mounted) return;

      ref.read(ocrProvider.notifier).clear();

      ref
          .read(toastProvider.notifier)
          .show('Hasil laboratorium berhasil disimpan');
    } catch (error) {
      debugPrint('Save laboratory document error: $error');

      if (mounted) {
        ref
            .read(toastProvider.notifier)
            .show('Gagal menyimpan hasil laboratorium');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasResult =
        widget.ocrResult?.trim().isNotEmpty ?? false;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: red50,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.science_outlined,
                  color: red600,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Laboratory Result',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Enter or paste your examination result.',
                      style: TextStyle(
                        fontSize: 10,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isOpening ? null : _runOcr,
              icon: Icon(
                _isOpening ? Icons.hourglass_top : Icons.add,
                size: 17,
              ),
              label: Text(
                _isOpening ? 'Loading...' : 'Enter Result',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: red600,
                side: const BorderSide(color: red100),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (hasResult) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: red50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Result Preview',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: red700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    widget.ocrResult!,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: textPrimary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveResult,
                      icon: _isSaving
                          ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(
                        Icons.save_outlined,
                        size: 16,
                      ),
                      label: Text(
                        _isSaving ? 'Saving...' : 'Save Document',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: red600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// LABORATORY INPUT SHEET
// ============================================================

class _OcrEntrySheet extends StatefulWidget {
  const _OcrEntrySheet();

  @override
  State<_OcrEntrySheet> createState() => _OcrEntrySheetState();
}

class _OcrEntrySheetState extends State<_OcrEntrySheet> {
  late final TextEditingController _controller;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isClosing) return;

    final value = _controller.text.trim();

    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan teks hasil laboratorium'),
        ),
      );
      return;
    }

    setState(() => _isClosing = true);
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Laboratory Result',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Paste the text from your laboratory report below.',
                style: TextStyle(
                  fontSize: 12,
                  color: textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _controller,
                cursorColor: red600,
                minLines: 5,
                maxLines: 9,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText:
                  'Example:\n'
                      'HbA1c: 5.4%\n'
                      'Fasting Glucose: 95 mg/dL\n'
                      'Date: 07 December 2026',
                  filled: true,
                  fillColor: backgroundColor,
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: red600,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isClosing ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Use This Text',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
