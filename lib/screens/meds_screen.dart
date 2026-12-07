import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../widgets/shared_widgets.dart';

const Color red50 = Color(0xFFFEF2F2);
const Color red100 = Color(0xFFFECACA);
const Color red600 = Color(0xFFDC2626);
const Color red700 = Color(0xFFB91C1C);

const Color medsBackground = Color(0xFFFFF8F8);
const Color medsText = Color(0xFF302629);
const Color medsMuted = Color(0xFF918488);
const Color medsBorder = Color(0xFFF1E3E4);

class MedsScreen extends ConsumerWidget {
  const MedsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meds = ref.watch(medicationsProvider);
    final reminders = ref.watch(remindersProvider);

    final todayReminders = _getTodayReminders(reminders);
    final enabledCount = reminders.where((r) => r.enabled).length;

    final schedule = _buildSchedule(meds, todayReminders);

    void toast(String message) {
      ref.read(toastProvider.notifier).show(message);
    }

    void back() {
      ref.read(screenProvider.notifier).go('home');
    }

    return Column(
      children: [
        TopBar(
          title: 'Obat Saya',
          onBack: back,
          rightIcon: Icons.add_rounded,
          onRight: () => _showMedicationDialog(context, ref, toast),
        ),

        Expanded(
          child: Container(
            color: medsBackground,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummary(
                    medicationCount: meds.length,
                    reminderCount: enabledCount,
                    onReminderTap: () {
                      ref.read(screenProvider.notifier).go('reminders');
                    },
                  ),

                  const SizedBox(height: 26),

                  _sectionTitle(
                    'Jadwal Hari Ini',
                    'Pengingat obat sesuai jadwal harianmu',
                  ),

                  const SizedBox(height: 13),

                  if (schedule.isEmpty)
                    _emptyCard(
                      icon: Icons.calendar_today_rounded,
                      title: 'Belum Ada Jadwal Hari Ini',
                      message:
                          'Tambahkan obat dan atur pengingat agar jadwal minum obatmu muncul di sini.',
                      buttonText: 'Atur Pengingat',
                      onTap: () {
                        ref.read(screenProvider.notifier).go('reminders');
                      },
                    )
                  else
                    ...schedule.map(
                      (group) => _ScheduleCard(
                        label: group.label,
                        reminders: group.reminders,
                        medications: meds,
                      ),
                    ),

                  const SizedBox(height: 17),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: _SectionHeading(
                          title: 'Daftar Obat',
                          subtitle: 'Obat yang tersimpan di akunmu',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _showMedicationDialog(context, ref, toast),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Tambah'),
                        style: TextButton.styleFrom(foregroundColor: red600),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (meds.isEmpty)
                    _emptyCard(
                      icon: Icons.medication_outlined,
                      title: 'Belum Ada Obat',
                      message:
                          'Obat yang kamu tambahkan akan ditampilkan di bagian ini.',
                      buttonText: 'Tambah Obat',
                      onTap: () => _showMedicationDialog(context, ref, toast),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: meds.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: 205,
                          ),
                      itemBuilder: (context, index) {
                        final medication = meds[index];

                        return _MedicationCard(
                          medication: medication,
                          onRefill: () async {
                            try {
                              await ref
                                  .read(medicationsProvider.notifier)
                                  .requestRefill(medication.id);

                              toast(
                                'Data isi ulang ${medication.name} berhasil dicatat.',
                              );
                            } catch (e) {
                              toast('Gagal mencatat isi ulang obat.');
                            }
                          },
                        );
                      },
                    ),

                  const SizedBox(height: 24),

                  _reminderInfo(
                    onTap: () {
                      ref.read(screenProvider.notifier).go('reminders');
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // RINGKASAN
  // ============================================================

  Widget _buildSummary({
    required int medicationCount,
    required int reminderCount,
    required VoidCallback onReminderTap,
  }) {
    final total = medicationCount + reminderCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [red600, red700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: red600.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.medication_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),

              const SizedBox(width: 13),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RINGKASAN OBAT',
                      style: TextStyle(
                        color: red100,
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Kelola obatmu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.health_and_safety_rounded,
                color: Color(0xFFFFDADA),
                size: 30,
              ),
            ],
          ),

          const SizedBox(height: 22),

          Container(height: 1, color: Colors.white.withValues(alpha: 0.22)),

          const SizedBox(height: 17),

          Row(
            children: [
              Expanded(
                child: _summaryValue(
                  medicationCount.toString(),
                  'Obat Tersimpan',
                ),
              ),
              Container(height: 42, width: 1, color: Colors.white24),
              Expanded(
                child: _summaryValue(
                  reminderCount.toString(),
                  'Pengingat Aktif',
                ),
              ),
              Container(height: 42, width: 1, color: Colors.white24),
              Expanded(child: _summaryValue(total.toString(), 'Total Data')),
            ],
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onReminderTap,
              icon: const Icon(Icons.notifications_active_outlined, size: 17),
              label: const Text('Kelola Pengingat'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _summaryValue(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFFDEDE),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // JUDUL BAGIAN
  // ============================================================

  static Widget _sectionTitle(String title, String subtitle) {
    return _SectionHeading(title: title, subtitle: subtitle);
  }

  // ============================================================
  // FILTER PENGINGAT HARI INI
  // ============================================================

  static List<Reminder> _getTodayReminders(List<Reminder> reminders) {
    final todayIndex = DateTime.now().weekday - 1;

    final result = reminders.where((reminder) {
      return reminder.enabled &&
          reminder.days.length > todayIndex &&
          reminder.days[todayIndex];
    }).toList();

    result.sort((a, b) {
      final aMinutes = a.time.hour * 60 + a.time.minute;
      final bMinutes = b.time.hour * 60 + b.time.minute;

      return aMinutes.compareTo(bMinutes);
    });

    return result;
  }

  // ============================================================
  // KELOMPOK JADWAL
  // ============================================================

  static List<_ScheduleGroup> _buildSchedule(
    List<Medication> medications,
    List<Reminder> reminders,
  ) {
    final grouped = <String, List<Reminder>>{
      'Pagi': [],
      'Siang': [],
      'Malam': [],
    };

    for (final reminder in reminders) {
      final hour = reminder.time.hour;

      if (hour < 12) {
        grouped['Pagi']!.add(reminder);
      } else if (hour < 17) {
        grouped['Siang']!.add(reminder);
      } else {
        grouped['Malam']!.add(reminder);
      }
    }

    return grouped.entries
        .where((entry) => entry.value.isNotEmpty)
        .map(
          (entry) => _ScheduleGroup(label: entry.key, reminders: entry.value),
        )
        .toList();
  }

  // ============================================================
  // EMPTY CARD
  // ============================================================

  static Widget _emptyCard({
    required IconData icon,
    required String title,
    required String message,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 23),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: medsBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: red50,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: red600, size: 28),
          ),

          const SizedBox(height: 13),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: medsText,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: medsMuted, fontSize: 11, height: 1.5),
          ),

          const SizedBox(height: 15),

          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: red600,
              side: const BorderSide(color: red100),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMASI PENGINGAT
  // ============================================================

  static Widget _reminderInfo({required VoidCallback onTap}) {
    return Material(
      color: const Color(0xFFFFEEEE),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: red600,
                ),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jangan Lewatkan Jadwal Obat',
                      style: TextStyle(
                        color: medsText,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Atur waktu pengingat sesuai kebutuhanmu.',
                      style: TextStyle(color: medsMuted, fontSize: 10),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: red600,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TAMBAH OBAT
  // ============================================================

  // ============================================================
  // TAMBAH OBAT
  // ============================================================

  void _showMedicationDialog(
    BuildContext context,
    WidgetRef ref,
    void Function(String) toast,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (ctx) {
        return _MedicationForm(
          onSave: (medication) async {
            await ref.read(medicationsProvider.notifier).add(medication);
          },
          onToast: toast,
        );
      },
    );
  }
}

// ============================================================
// JUDUL BAGIAN
// ============================================================

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: medsText,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: medsMuted, fontSize: 11)),
      ],
    );
  }
}

// ============================================================
// MODEL KELOMPOK JADWAL
// ============================================================

class _ScheduleGroup {
  final String label;
  final List<Reminder> reminders;

  const _ScheduleGroup({required this.label, required this.reminders});
}

// ============================================================
// KARTU JADWAL
// ============================================================

class _ScheduleCard extends StatelessWidget {
  final String label;
  final List<Reminder> reminders;
  final List<Medication> medications;

  const _ScheduleCard({
    required this.label,
    required this.reminders,
    required this.medications,
  });

  @override
  Widget build(BuildContext context) {
    IconData periodIcon;

    switch (label) {
      case 'Pagi':
        periodIcon = Icons.wb_sunny_outlined;
        break;
      case 'Siang':
        periodIcon = Icons.wb_cloudy_outlined;
        break;
      default:
        periodIcon = Icons.nightlight_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: medsBorder),
        boxShadow: [
          BoxShadow(
            color: red700.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: red50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(periodIcon, color: red600, size: 20),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: medsText,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),

              Text(
                '${reminders.length} jadwal',
                style: const TextStyle(color: medsMuted, fontSize: 11),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Divider(height: 1, color: medsBorder),

          const SizedBox(height: 7),

          ...reminders.map((reminder) {
            final medication = medications.cast<Medication?>().firstWhere(
              (med) => med?.name == reminder.medicationName,
              orElse: () => null,
            );

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: red50,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      reminder.time.format(context),
                      style: const TextStyle(
                        color: red700,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),

                  const SizedBox(width: 11),

                  const Icon(
                    Icons.medication_outlined,
                    color: red600,
                    size: 20,
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.medicationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: medsText,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          medication?.dose ?? 'Informasi dosis tidak tersedia',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: medsMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: medsMuted,
                    size: 18,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ============================================================
// KARTU OBAT
// ============================================================

class _MedicationCard extends StatelessWidget {
  final Medication medication;
  final VoidCallback onRefill;

  const _MedicationCard({required this.medication, required this.onRefill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: medsBorder),
        boxShadow: [
          BoxShadow(
            color: red700.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: red50,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.medication_rounded,
              color: red600,
              size: 23,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            medication.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: medsText,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            medication.dose,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: red700,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            medication.condition,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: medsMuted, fontSize: 10),
          ),

          const Spacer(),

          const Divider(height: 15, color: medsBorder),

          Row(
            children: [
              Expanded(
                child: Text(
                  '${medication.refills} isi ulang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: medsMuted, fontSize: 10),
                ),
              ),

              InkWell(
                onTap: onRefill,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  child: Text(
                    'Isi Ulang',
                    style: TextStyle(
                      color: red600,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FORM TAMBAH OBAT
// ============================================================

class _MedicationForm extends StatefulWidget {
  final Future<void> Function(Medication medication) onSave;
  final void Function(String message) onToast;

  const _MedicationForm({required this.onSave, required this.onToast});

  @override
  State<_MedicationForm> createState() => _MedicationFormState();
}

class _MedicationFormState extends State<_MedicationForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _doseController;
  late final TextEditingController _conditionController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _doseController = TextEditingController();
    _conditionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _conditionController.dispose();

    super.dispose();
  }

  Future<void> _saveMedication() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();
    final dose = _doseController.text.trim();
    final condition = _conditionController.text.trim();

    final medication = Medication(
      id: '',
      name: name,
      dose: dose.isEmpty ? '—' : dose,
      condition: condition.isEmpty ? '—' : condition,
      refills: 0,
    );

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.onSave(medication);

      if (!mounted) return;

      Navigator.of(context).pop();
      widget.onToast('$name berhasil ditambahkan.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      widget.onToast('Gagal menyimpan obat. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: medsBorder,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Tambah Obat',
                  style: TextStyle(
                    color: medsText,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Masukkan informasi obat yang ingin disimpan.',
                  style: TextStyle(color: medsMuted, fontSize: 12),
                ),

                const SizedBox(height: 22),

                _buildInput(
                  controller: _nameController,
                  label: 'Nama Obat',
                  hint: 'Contoh: Paracetamol',
                  icon: Icons.medication_outlined,
                  requiredField: true,
                ),

                const SizedBox(height: 14),

                _buildInput(
                  controller: _doseController,
                  label: 'Dosis Obat',
                  hint: 'Contoh: 500 mg',
                  icon: Icons.science_outlined,
                ),

                const SizedBox(height: 14),

                _buildInput(
                  controller: _conditionController,
                  label: 'Keterangan Penggunaan',
                  hint: 'Contoh: Setelah makan',
                  icon: Icons.info_outline_rounded,
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveMedication,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Obat'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red600,
                      disabledBackgroundColor: red100,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text(
                      'Batal',
                      style: TextStyle(color: medsMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool requiredField = false,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isSaving,
      textCapitalization: TextCapitalization.sentences,
      validator: requiredField
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return '$label wajib diisi.';
              }

              return null;
            }
          : null,
      decoration: InputDecoration(
        labelText: requiredField ? '$label *' : label,
        hintText: hint,
        prefixIcon: Icon(icon, color: red600, size: 20),
        filled: true,
        fillColor: medsBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: medsBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: medsBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: red600, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: red600),
        ),
      ),
    );
  }
}
