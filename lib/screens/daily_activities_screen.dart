
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';

const Color _primary = Color(0xFFD94F50);
const Color _background = Color(0xFFFFF8F8);
const Color _textDark = Color(0xFF302629);
const Color _textMuted = Color(0xFF918488);
const Color _border = Color(0xFFF1E3E4);

class DailyActivitiesScreen extends ConsumerWidget {
  const DailyActivitiesScreen({super.key});

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _showForm(
      BuildContext context,
      WidgetRef ref, {
        DailyActivity? activity,
      }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _DailyActivityFormDialog(
          activity: activity,
          onSave: (data) async {
            if (activity == null) {
              await ref
                  .read(dailyActivitiesProvider.notifier)
                  .add(data);
            } else {
              await ref
                  .read(dailyActivitiesProvider.notifier)
                  .update(data);
            }
          },
        );
      },
    );
  }

  Future<void> _delete(
      BuildContext context,
      WidgetRef ref,
      DailyActivity activity,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Aktivitas'),
        content: Text(
          'Hapus aktivitas "${activity.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref
            .read(dailyActivitiesProvider.notifier)
            .remove(activity.id);
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus aktivitas: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(dailyActivitiesProvider);

    final sorted = [...activities]
      ..sort((a, b) {
        final dateA = DateTime(
          a.date.year,
          a.date.month,
          a.date.day,
          a.hour,
          a.minute,
        );

        final dateB = DateTime(
          b.date.year,
          b.date.month,
          b.date.day,
          b.hour,
          b.minute,
        );

        return dateA.compareTo(dateB);
      });

    final completed = activities
        .where((a) => a.isCompleted)
        .length;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: _textDark,
        ),
        title: const Text(
          'Aktivitas Harian',
          style: TextStyle(
            color: _textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              10,
              20,
              18,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    _primary,
                    Color(0xFFE4777A),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tetap Jaga Kesehatan!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$completed dari ${activities.length} aktivitas selesai',
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: activities.isEmpty
                        ? 0
                        : completed / activities.length,
                    backgroundColor: Colors.white30,
                    valueColor:
                    const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: sorted.isEmpty
                ? const Center(
              child: Text(
                'Belum ada aktivitas.\n'
                    'Tambahkan aktivitas harianmu!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _textMuted,
                ),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                20,
                0,
                20,
                90,
              ),
              itemCount: sorted.length,
              itemBuilder: (context, index) {
                final activity = sorted[index];

                return _activityCard(
                  context,
                  ref,
                  activity,
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Aktivitas'),
      ),
    );
  }

  Widget _activityCard(
      BuildContext context,
      WidgetRef ref,
      DailyActivity activity,
      ) {
    final time =
        '${activity.hour.toString().padLeft(2, '0')}:'
        '${activity.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Checkbox(
            value: activity.isCompleted,
            activeColor: _primary,
            onChanged: (_) {
              ref
                  .read(dailyActivitiesProvider.notifier)
                  .toggle(activity.id);
            },
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: TextStyle(
                    color: _textDark,
                    fontWeight: FontWeight.bold,
                    decoration: activity.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${activity.category} • $time',
                  style: const TextStyle(
                    color: _textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDate(activity.date),
                  style: const TextStyle(
                    color: _textMuted,
                    fontSize: 12,
                  ),
                ),
                if (activity.note.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    activity.note,
                    style: const TextStyle(
                      color: _textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showForm(
                  context,
                  ref,
                  activity: activity,
                );
              } else if (value == 'delete') {
                _delete(context, ref, activity);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: Text('Ubah'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================================================
// FORM DIALOG AKTIVITAS HARIAN
// ======================================================

class _DailyActivityFormDialog extends StatefulWidget {
  final DailyActivity? activity;
  final Future<void> Function(DailyActivity data) onSave;

  const _DailyActivityFormDialog({
    this.activity,
    required this.onSave,
  });

  @override
  State<_DailyActivityFormDialog> createState() =>
      _DailyActivityFormDialogState();
}

class _DailyActivityFormDialogState
    extends State<_DailyActivityFormDialog> {
  late final TextEditingController titleController;
  late final TextEditingController noteController;

  late String category;
  late DateTime selectedDate;
  late TimeOfDay selectedTime;

  bool isSaving = false;

  static const categories = [
    'Olahraga',
    'Minum Air',
    'Istirahat',
    'Vitamin',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();

    final activity = widget.activity;

    titleController = TextEditingController(
      text: activity?.title ?? '',
    );

    noteController = TextEditingController(
      text: activity?.note ?? '',
    );

    category = activity?.category ?? 'Olahraga';

    selectedDate = activity?.date ?? DateTime.now();

    selectedTime = TimeOfDay(
      hour: activity?.hour ?? 7,
      minute: activity?.minute ?? 0,
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    noteController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _save() async {
    if (titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nama aktivitas wajib diisi.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    final oldActivity = widget.activity;

    final data = DailyActivity(
      id: oldActivity?.id ?? '',
      title: titleController.text.trim(),
      category: category,
      date: DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
      ),
      hour: selectedTime.hour,
      minute: selectedTime.minute,
      note: noteController.text.trim(),
      isCompleted: oldActivity?.isCompleted ?? false,
    );

    try {
      await widget.onSave(data);

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.activity == null
            ? 'Tambah Aktivitas'
            : 'Ubah Aktivitas',
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              enabled: !isSaving,
              decoration: const InputDecoration(
                labelText: 'Nama aktivitas',
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(
                labelText: 'Kategori',
              ),
              items: categories.map((item) {
                return DropdownMenuItem(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: isSaving
                  ? null
                  : (value) {
                if (value != null) {
                  setState(() {
                    category = value;
                  });
                }
              },
            ),

            const SizedBox(height: 12),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.calendar_month,
                color: _primary,
              ),
              title: Text(_formatDate(selectedDate)),
              onTap: isSaving
                  ? null
                  : () async {
                final result = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );

                if (result != null && mounted) {
                  setState(() {
                    selectedDate = result;
                  });
                }
              },
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.access_time,
                color: _primary,
              ),
              title: Text(selectedTime.format(context)),
              onTap: isSaving
                  ? null
                  : () async {
                final result = await showTimePicker(
                  context: context,
                  initialTime: selectedTime,
                );

                if (result != null && mounted) {
                  setState(() {
                    selectedTime = result;
                  });
                }
              },
            ),

            TextField(
              controller: noteController,
              enabled: !isSaving,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving
              ? null
              : () {
            Navigator.of(context).pop();
          },
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
          ),
          onPressed: isSaving ? null : _save,
          child: isSaving
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
