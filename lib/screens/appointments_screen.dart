import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';

const Color _primary = Color(0xFFD94F50);
const Color _background = Color(0xFFFFF8F8);
const Color _textDark = Color(0xFF302629);
const Color _textMuted = Color(0xFF918488);
const Color _border = Color(0xFFF1E3E4);

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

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

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, {
    Appointment? appointment,
  }) async {
    final titleController = TextEditingController(
      text: appointment?.title ?? '',
    );
    final facilityController = TextEditingController(
      text: appointment?.facility ?? '',
    );
    final doctorController = TextEditingController(
      text: appointment?.doctor ?? '',
    );
    final noteController = TextEditingController(text: appointment?.note ?? '');

    DateTime selectedDate = appointment?.date ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                appointment == null ? 'Tambah Jadwal' : 'Ubah Jadwal',
                style: const TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _formField(titleController, 'Nama pemeriksaan'),
                    const SizedBox(height: 12),
                    _formField(facilityController, 'Fasilitas kesehatan'),
                    const SizedBox(height: 12),
                    _formField(doctorController, 'Nama dokter'),
                    const SizedBox(height: 12),

                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );

                        if (date == null) return;

                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(selectedDate),
                        );

                        setDialogState(() {
                          selectedDate = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time?.hour ?? selectedDate.hour,
                            time?.minute ?? selectedDate.minute,
                          );
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month, color: _primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${_formatDate(selectedDate)} • '
                                '${_formatTime(selectedDate)}',
                                style: const TextStyle(color: _textDark),
                              ),
                            ),
                            const Icon(Icons.edit_calendar, size: 18),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                    _formField(noteController, 'Catatan tambahan', maxLines: 3),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: _textMuted),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (titleController.text.trim().isEmpty ||
                        facilityController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Nama pemeriksaan dan fasilitas wajib diisi.',
                          ),
                        ),
                      );
                      return;
                    }

                    final data = Appointment(
                      id: appointment?.id ?? '',
                      title: titleController.text.trim(),
                      facility: facilityController.text.trim(),
                      doctor: doctorController.text.trim(),
                      date: selectedDate,
                      note: noteController.text.trim(),
                    );

                    try {
                      if (appointment == null) {
                        await ref.read(appointmentsProvider.notifier).add(data);
                      } else {
                        await ref
                            .read(appointmentsProvider.notifier)
                            .update(data);
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Gagal menyimpan: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    facilityController.dispose();
    doctorController.dispose();
    noteController.dispose();
  }

  Widget _formField(
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: _background,
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
      ),
    );
  }

  Future<void> _deleteAppointment(
    BuildContext context,
    WidgetRef ref,
    Appointment appointment,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Jadwal'),
        content: const Text(
          'Apakah kamu yakin ingin menghapus jadwal pemeriksaan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(appointmentsProvider.notifier).remove(appointment.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentsProvider);

    final sortedAppointments = [...appointments]
      ..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: const Text(
          'Jadwal Pemeriksaan',
          style: TextStyle(color: _textDark, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: _textDark),
      ),
      body: appointments.isEmpty
          ? _emptyState()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _headerCard(appointments.length),
                const SizedBox(height: 22),
                const Text(
                  'Daftar Jadwal',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 12),
                ...sortedAppointments.map(
                  (appointment) => _appointmentCard(context, ref, appointment),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Jadwal'),
      ),
    );
  }

  Widget _headerCard(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_primary, Color(0xFFE4777A)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white24,
            child: Icon(
              Icons.medical_services_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pemeriksaan Kesehatan',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$count jadwal tersimpan',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(
    BuildContext context,
    WidgetRef ref,
    Appointment appointment,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  appointment.title,
                  style: const TextStyle(
                    color: _textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showForm(context, ref, appointment: appointment);
                  } else if (value == 'delete') {
                    _deleteAppointment(context, ref, appointment);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoRow(Icons.local_hospital_outlined, appointment.facility),
          if (appointment.doctor.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoRow(Icons.person_outline, appointment.doctor),
          ],
          const SizedBox(height: 8),
          _infoRow(
            Icons.calendar_today_outlined,
            '${_formatDate(appointment.date)} • '
            '${_formatTime(appointment.date)}',
          ),
          if (appointment.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                appointment.note,
                style: const TextStyle(color: _textMuted, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _primary),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: _textMuted, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFFEEEE),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: _primary,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Jadwal',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan jadwal pemeriksaan kesehatan '
              'agar tidak lupa dengan kunjungan berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
