
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/journal_constants.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../widgets/shared_widgets.dart';

const Color red50 = Color(0xFFFEF2F2);
const Color red100 = Color(0xFFFECACA);
const Color red600 = Color(0xFFDC2626);
const Color red700 = Color(0xFFB91C1C);

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  String _tab = 'All';

  @override
  Widget build(BuildContext context) {
    void back() {
      ref.read(screenProvider.notifier).go('home');
    }

    final all = ref.watch(journalProvider);

    final entries = _tab == 'All'
        ? all
        : all.where((e) => e.type == tabToType[_tab]).toList();

    return Column(
      children: [
        TopBar(
          title: 'Treatment Journal',
          onBack: back,
          rightIcon: Icons.add,
          onRight: () => _showJournalForm(
            context: context,
            entry: null,
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Journal statistics
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat(
                        value: '${all.length}',
                        label: 'Entries',
                      ),
                      _Stat(
                        value:
                        '${all.where((e) => e.type == 'Visit').length}',
                        label: 'Visits',
                      ),
                      _Stat(
                        value:
                        '${all.map((e) => e.facility).toSet().length}',
                        label: 'Facilities',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Filter tabs
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: journalTabs.length,
                    separatorBuilder: (_, _) =>
                    const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final t = journalTabs[i];
                      final active = _tab == t;

                      return GestureDetector(
                        onTap: () {
                          setState(() => _tab = t);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? red600
                                : Colors.transparent,
                            border: active
                                ? null
                                : Border.all(color: slate200),
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            t,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                              active ? Colors.white : slate500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Journal timeline
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No journal entries yet',
                        style: TextStyle(color: slate400),
                      ),
                    ),
                  )
                else
                  Stack(
                    children: [
                      Positioned(
                        left: 19,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 1,
                          color: red100,
                        ),
                      ),

                      Column(
                        children: entries.map((entry) {
                          return Padding(
                            padding:
                            const EdgeInsets.only(bottom: 20),
                            child: Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 40,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: red50,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: red100,
                                          ),
                                        ),
                                        child: Icon(
                                          entry.icon,
                                          size: 16,
                                          color: red700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        entry.date,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 9,
                                          color: slate400,
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: red100,
                                      ),
                                      borderRadius:
                                      BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              entry.type.toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight:
                                                FontWeight.w800,
                                                color: red700,
                                                letterSpacing: 0.5,
                                              ),
                                            ),

                                            const SizedBox(width: 8),

                                            Expanded(
                                              child: Text(
                                                entry.facility,
                                                textAlign:
                                                TextAlign.end,
                                                overflow:
                                                TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: slate400,
                                                ),
                                              ),
                                            ),

                                            const SizedBox(width: 4),

                                            // Entry actions
                                            PopupMenuButton<String>(
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              onSelected: (value) {
                                                if (value == 'edit') {
                                                  _showJournalForm(
                                                    context: context,
                                                    entry: entry,
                                                  );
                                                } else if (value ==
                                                    'delete') {
                                                  _confirmDelete(entry);
                                                }
                                              },
                                              itemBuilder: (context) =>
                                              const [
                                                PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.edit_outlined,
                                                        size: 18,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text('Edit'),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.delete_outline,
                                                        size: 18,
                                                        color: red600,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text(
                                                        'Delete',
                                                        style: TextStyle(
                                                          color: red600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 4),

                                        Text(
                                          entry.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: slate900,
                                          ),
                                        ),

                                        Text(
                                          entry.person,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: slate400,
                                          ),
                                        ),

                                        const SizedBox(height: 8),

                                        Text(
                                          entry.note,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: slate700,
                                            height: 1.5,
                                          ),
                                        ),

                                        if (entry.tags.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: entry.tags
                                                .map(
                                                  (tag) => TagChip(
                                                label: tag,
                                              ),
                                            )
                                                .toList(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Add or edit journal entry
  void _showJournalForm({
    required BuildContext context,
    required JournalEntry? entry,
  }) {
    final isEditing = entry != null;

    final titleCtrl = TextEditingController(
      text: entry?.title ?? '',
    );

    final facilityCtrl = TextEditingController(
      text: entry?.facility == 'Not specified'
          ? ''
          : entry?.facility ?? '',
    );

    final personCtrl = TextEditingController(
      text: entry?.person == '—'
          ? ''
          : entry?.person ?? '',
    );

    final noteCtrl = TextEditingController(
      text: entry?.note ?? '',
    );

    String type = entry?.type ?? 'Visit';
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing
                          ? 'Edit journal entry'
                          : 'New journal entry',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: slate900,
                      ),
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: InputDecoration(
                        labelText: 'Type',
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: red600,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Visit',
                          child: Text('Visit'),
                        ),
                        DropdownMenuItem(
                          value: 'Lab',
                          child: Text('Lab'),
                        ),
                        DropdownMenuItem(
                          value: 'Prescription',
                          child: Text('Prescription'),
                        ),
                        DropdownMenuItem(
                          value: 'Procedure',
                          child: Text('Procedure'),
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (value) {
                        setSheetState(() {
                          type = value ?? type;
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    _JournalTextField(
                      controller: titleCtrl,
                      label: 'Title',
                      enabled: !isSaving,
                    ),

                    const SizedBox(height: 12),

                    _JournalTextField(
                      controller: facilityCtrl,
                      label: 'Facility',
                      enabled: !isSaving,
                    ),

                    const SizedBox(height: 12),

                    _JournalTextField(
                      controller: personCtrl,
                      label: 'Doctor / person',
                      enabled: !isSaving,
                    ),

                    const SizedBox(height: 12),

                    _JournalTextField(
                      controller: noteCtrl,
                      label: 'Notes',
                      maxLines: 3,
                      enabled: !isSaving,
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                          final title =
                          titleCtrl.text.trim();

                          if (title.isEmpty) {
                            ScaffoldMessenger.of(
                              sheetContext,
                            ).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Title is required',
                                ),
                              ),
                            );
                            return;
                          }

                          final now = DateTime.now();

                          const months = [
                            'JAN',
                            'FEB',
                            'MAR',
                            'APR',
                            'MAY',
                            'JUN',
                            'JUL',
                            'AUG',
                            'SEP',
                            'OCT',
                            'NOV',
                            'DEC',
                          ];

                          final journalEntry = JournalEntry(
                            id: entry?.id ?? '',
                            type: type,
                            date: entry?.date ??
                                '${now.day.toString().padLeft(2, '0')} '
                                    '${months[now.month - 1]}',
                            facility:
                            facilityCtrl.text.trim().isEmpty
                                ? 'Not specified'
                                : facilityCtrl.text.trim(),
                            title: title,
                            person:
                            personCtrl.text.trim().isEmpty
                                ? '—'
                                : personCtrl.text.trim(),
                            note: noteCtrl.text.trim(),
                            tags: entry?.tags ?? const [],
                            icon: _iconForType(type),
                          );

                          setSheetState(() {
                            isSaving = true;
                          });

                          try {
                            if (isEditing) {
                              await ref
                                  .read(
                                journalProvider.notifier,
                              )
                                  .update(journalEntry);
                            } else {
                              await ref
                                  .read(
                                journalProvider.notifier,
                              )
                                  .add(journalEntry);
                            }

                            if (!sheetContext.mounted ||
                                !mounted) {
                              return;
                            }

                            Navigator.of(sheetContext).pop();

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Journal entry updated'
                                      : 'Journal entry saved',
                                ),
                              ),
                            );
                          } catch (e, stackTrace) {
                            debugPrint(
                              'Journal save error: $e',
                            );
                            debugPrintStack(
                              stackTrace: stackTrace,
                            );

                            if (!sheetContext.mounted) {
                              return;
                            }

                            setSheetState(() {
                              isSaving = false;
                            });

                            ScaffoldMessenger.of(
                              sheetContext,
                            ).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to save: $e',
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: red600,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: red100,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        child: isSaving
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : Text(
                          isEditing
                              ? 'Update entry'
                              : 'Save entry',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      titleCtrl.dispose();
      facilityCtrl.dispose();
      personCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  // Delete confirmation
  Future<void> _confirmDelete(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete journal entry?'),
        content: Text(
          'Are you sure you want to delete "${entry.title}"?',
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              'Delete',
              style: TextStyle(
                color: red600,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(journalProvider.notifier)
          .remove(entry.id);

      if (!mounted) return;

      ref
          .read(toastProvider.notifier)
          .show('Journal entry deleted');
    } catch (e) {
      if (!mounted) return;

      ref
          .read(toastProvider.notifier)
          .show('Failed to delete journal entry: $e');
    }
  }

  // Select icon based on entry type
  IconData _iconForType(String type) {
    return switch (type) {
      'Lab' => Icons.science,
      'Prescription' => Icons.medication,
      'Procedure' => Icons.monitor_heart,
      _ => Icons.medical_services,
    };
  }
}

class _JournalTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final bool enabled;

  const _JournalTextField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLines: maxLines,
      cursorColor: red600,
      decoration: InputDecoration(
        labelText: label,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: red600,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: slate900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: slate400,
          ),
        ),
      ],
    );
  }
}
