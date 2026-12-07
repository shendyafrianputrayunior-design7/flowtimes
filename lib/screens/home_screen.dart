import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  // FLOWTIME COLOR PALETTE
  static const Color primary = Color(0xFFD94F50);
  static const Color primaryDark = Color(0xFFB93643);
  static const Color primarySoft = Color(0xFFE4777A);
  static const Color background = Color(0xFFFFF8F8);
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xFF302629);
  static const Color textMuted = Color(0xFF918488);
  static const Color borderColor = Color(0xFFF1E3E4);
  static const Color lightPink = Color(0xFFFFEEEE);
  static const Color palePink = Color(0xFFFFF4F4);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final medications = ref.watch(medicationsProvider);
    final reminders = ref.watch(remindersProvider);
    final caregivers = ref.watch(caregiversProvider);
    final journal = ref.watch(journalProvider);
    final metrics = ref.watch(metricsProvider);
    final appointments = ref.watch(appointmentsProvider);
    final dailyActivities = ref.watch(dailyActivitiesProvider);

    final caregiverCount = caregivers.length;
    final journalCount = journal.length;
    final metricCount = metrics.length;

    final firstName = profile.name.trim().isEmpty
        ? 'Pengguna'
        : profile.name.trim().split(' ').first;

    final today = DateTime.now();
    final todayLabel = _formatDate(today);

    final todayReminders =
        reminders.where((reminder) {
          final todayIndex = today.weekday - 1;

          return reminder.enabled &&
              reminder.days.length > todayIndex &&
              reminder.days[todayIndex];
        }).toList()..sort((a, b) {
          final aMinutes = a.time.hour * 60 + a.time.minute;
          final bMinutes = b.time.hour * 60 + b.time.minute;
          return aMinutes.compareTo(bMinutes);
        });

    final enabledReminderCount = reminders
        .where((reminder) => reminder.enabled)
        .length;

    final displayedReminders = todayReminders.take(5).toList();

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // HEADER
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todayLabel,
                              style: const TextStyle(
                                color: textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Halo, $firstName ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: textDark,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Mari jaga kesehatanmu hari ini.',
                              style: TextStyle(color: textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      _CircleButton(
                        icon: Icons.notifications_none_rounded,
                        onTap: () => _go(ref, 'reminders'),
                      ),
                      const SizedBox(width: 10),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: lightPink,
                        child: Text(
                          profile.initials.trim().isEmpty
                              ? 'U'
                              : profile.initials,
                          style: const TextStyle(
                            color: primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // RINGKASAN KESEHATAN
                  _sectionTitle(
                    'Ringkasan Kesehatan',
                    'Ringkasan kondisi dan aktivitas kesehatanmu',
                  ),
                  const SizedBox(height: 13),

                  Container(
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE65F60), Color(0xFFC83E50)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withOpacity(0.20),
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
                                Icons.favorite_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ringkasan Kondisi Kesehatan',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Data kesehatan yang tercatat',
                                    style: TextStyle(
                                      color: Color(0xFFFFE3E3),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.health_and_safety_rounded,
                              color: Color(0xFFFFDADA),
                              size: 28,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Container(
                          height: 1,
                          color: Colors.white.withOpacity(0.22),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _summaryValue(
                                medications.length.toString(),
                                'Obat',
                                'Obat tercatat',
                              ),
                            ),
                            _summaryDivider(),
                            Expanded(
                              child: _summaryValue(
                                enabledReminderCount.toString(),
                                'Pengingat',
                                'Pengingat aktif',
                              ),
                            ),
                            _summaryDivider(),
                            Expanded(
                              child: _summaryValue(
                                caregiverCount.toString(),
                                'Pendamping',
                                'Terdaftar',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 27),

                  // DATA KESEHATAN
                  _sectionTitle(
                    'Data Kesehatan',
                    'Pantau hasil pemeriksaan dan kondisi tubuhmu',
                    action: 'Lihat semua',
                    onAction: () => _go(ref, 'metrics'),
                  ),
                  const SizedBox(height: 13),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.48,
                    children: [
                      _MetricTile(
                        icon: Icons.water_drop_rounded,
                        iconColor: primary,
                        cardColor: const Color(0xFFFFEEEE),
                        title: 'Gula Darah (HbA1c)',
                        value: _displayValue(profile.hba1c),
                      ),
                      _MetricTile(
                        icon: Icons.favorite_rounded,
                        iconColor: primaryDark,
                        cardColor: const Color(0xFFFFF1F1),
                        title: 'Tekanan Darah',
                        value: _displayValue(profile.bpAvg),
                      ),
                      _MetricTile(
                        icon: Icons.monitor_weight_rounded,
                        iconColor: const Color(0xFFC65B61),
                        cardColor: const Color(0xFFFFE8E9),
                        title: 'Berat Badan',
                        value: _displayValue(profile.weight),
                      ),
                      _MetricTile(
                        icon: Icons.height_rounded,
                        iconColor: primarySoft,
                        cardColor: const Color(0xFFFFF4F4),
                        title: 'Tinggi Badan',
                        value: _displayValue(profile.height),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
                  Text(
                    '$metricCount data kesehatan tersimpan',
                    style: const TextStyle(color: textMuted, fontSize: 10),
                  ),

                  const SizedBox(height: 27),

                  // JADWAL OBAT
                  _sectionTitle(
                    'Jadwal Obat',
                    'Jadwal obat yang perlu diperhatikan hari ini',
                    action: 'Lihat semua',
                    onAction: () => _go(ref, 'meds'),
                  ),
                  const SizedBox(height: 13),

                  if (displayedReminders.isEmpty)
                    const _EmptyCard(
                      icon: Icons.medication_rounded,
                      iconColor: primary,
                      cardColor: lightPink,
                      title: 'Belum Ada Pengingat Obat',
                      message: 'Belum ada pengingat obat aktif untuk hari ini.',
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: _cardDecoration(),
                      child: Column(
                        children: [
                          for (
                            int i = 0;
                            i < displayedReminders.length;
                            i++
                          ) ...[
                            _ReminderTile(reminder: displayedReminders[i]),
                            if (i < displayedReminders.length - 1)
                              const Divider(height: 22, color: borderColor),
                          ],
                        ],
                      ),
                    ),

                  const SizedBox(height: 27),

                  // EDUKASI KESEHATAN
                  _sectionTitle(
                    'Edukasi Kesehatan',
                    'Pelajari informasi kesehatan melalui artikel edukasi',
                  ),
                  const SizedBox(height: 13),

                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => _go(ref, 'health_education'),
                      borderRadius: BorderRadius.circular(20),
                      child: Ink(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFEEEE), Color(0xFFFFF6F6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF3DCDD)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.menu_book_rounded,
                                    color: primary,
                                    size: 25,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pelajari Lebih Lanjut tentang Kesehatan',
                                        style: TextStyle(
                                          color: primaryDark,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 7),
                                      Text(
                                        'Temukan berbagai artikel tentang '
                                        'penggunaan obat yang aman, pola '
                                        'hidup sehat, pencegahan penyakit, '
                                        'dan informasi kesehatan lainnya.',
                                        style: TextStyle(
                                          color: Color(0xFF8F686B),
                                          height: 1.55,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.menu_book_outlined,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Baca Materi Edukasi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 27),

                  // CATATAN KESEHATAN
                  _sectionTitle(
                    'Catatan Kesehatan',
                    'Catatan pemeriksaan dan aktivitas kesehatan',
                    action: 'Buka catatan',
                    onAction: () => _go(ref, 'journal'),
                  ),
                  const SizedBox(height: 13),

                  _NavigationTile(
                    icon: Icons.calendar_month_rounded,
                    iconColor: primary,
                    cardColor: const Color(0xFFFFEEEE),
                    title: 'Jadwal Pemeriksaan',
                    subtitle: '${appointments.length} jadwal tersimpan',
                    onTap: () => _go(ref, 'appointments'),
                  ),

                  const SizedBox(height: 11),

                  _NavigationTile(
                    icon: Icons.folder_rounded,
                    iconColor: primaryDark,
                    cardColor: const Color(0xFFFFF1F1),
                    title: 'Dokumen Kesehatan',
                    subtitle: 'Lihat dokumen kesehatanmu',
                    onTap: () => _go(ref, 'records'),
                  ),

                  const SizedBox(height: 27),

                  // TIM PENDAMPING
                  _sectionTitle(
                    'Tim Pendamping',
                    'Orang yang membantu mendukung kesehatanmu',
                    action: 'Lihat semua',
                    onAction: () => _go(ref, 'caregivers'),
                  ),
                  const SizedBox(height: 13),

                  _NavigationTile(
                    icon: Icons.people_alt_rounded,
                    iconColor: primary,
                    cardColor: const Color(0xFFFFE8E9),
                    title: 'Pendamping Kesehatan',
                    subtitle: '$caregiverCount pendamping terdaftar',
                    onTap: () => _go(ref, 'caregivers'),
                  ),

                  const SizedBox(height: 11),

                  _NavigationTile(
                    icon: Icons.emergency_rounded,
                    iconColor: primaryDark,
                    cardColor: const Color(0xFFFFEEEE),
                    title: 'Akses Darurat',
                    subtitle: 'Akses informasi saat keadaan darurat',
                    onTap: () => _go(ref, 'emergency'),
                  ),

                  const SizedBox(height: 27),


                  // MORE SERVICES
                  _sectionTitle(
                    'More Services',
                    'Layanan tambahan untuk mendukung kesehatanmu',
                  ),
                  const SizedBox(height: 13),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.0,
                    children: [
                      _ServiceTile(
                        icon: Icons.checklist_rounded,
                        title: 'Aktivitas Harian',
                        subtitle: '${dailyActivities.length} aktivitas tersimpan',
                        onTap: () => _go(ref, 'daily_activities'),
                      ),
                      _ServiceTile(
                        icon: Icons.notifications_active_outlined,
                        title: 'Pengingat',
                        subtitle: 'Atur pengingat kesehatan',
                        onTap: () => _go(ref, 'reminders'),
                      ),
                      _ServiceTile(
                        icon: Icons.monitor_heart_outlined,
                        title: 'Data Kesehatan',
                        subtitle: '$metricCount data tersimpan',
                        onTap: () => _go(ref, 'metrics'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 27),


                  // PROFIL
                  _sectionTitle(
                    'Profil Saya',
                    'Informasi dasar akun kesehatanmu',
                    action: 'Ubah',
                    onAction: () => _go(ref, 'profile'),
                  ),
                  const SizedBox(height: 13),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFFED7777), Color(0xFFC83E50)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 23,
                            backgroundColor: lightPink,
                            child: Text(
                              profile.initials.trim().isEmpty
                                  ? 'U'
                                  : profile.initials,
                              style: const TextStyle(
                                color: primaryDark,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name.trim().isEmpty
                                    ? 'Profil Pengguna'
                                    : profile.name,
                                style: const TextStyle(
                                  color: textDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'ID Pengguna: ${profile.patientId.isEmpty ? '-' : profile.patientId}',
                                style: const TextStyle(
                                  color: textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: textMuted,
                          size: 15,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // FOOTER
                  Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          color: primary,
                          size: 19,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'FlowTime • Kesehatanmu, Prioritas Kami',
                          style: TextStyle(
                            color: textMuted.withOpacity(0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NAVIGATION
  static void _go(WidgetRef ref, String screen) {
    ref.read(screenProvider.notifier).go(screen);
  }

  // FORMAT TANGGAL INDONESIA
  static String _formatDate(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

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

    return '${weekdays[date.weekday - 1]}, '
        '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // DISPLAY VALUE
  static String _displayValue(String value) {
    return value.trim().isEmpty || value == '—' ? '--' : value;
  }

  // SECTION TITLE
  static Widget _sectionTitle(
    String title,
    String subtitle, {
    String? action,
    VoidCallback? onAction,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: textMuted, fontSize: 11),
              ),
            ],
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: primary,
              padding: const EdgeInsets.symmetric(horizontal: 5),
            ),
            child: Text(
              action,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }

  // SUMMARY VALUE
  static Widget _summaryValue(String value, String title, String subtitle) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 9, color: Color(0xFFFFDEDE)),
        ),
      ],
    );
  }

  // SUMMARY DIVIDER
  static Widget _summaryDivider() {
    return Container(
      height: 49,
      width: 1,
      color: Colors.white.withOpacity(0.25),
      margin: const EdgeInsets.symmetric(horizontal: 7),
    );
  }

  // CARD DECORATION
  static BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
          color: primaryDark.withOpacity(0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

// =======================================================
// CIRCLE BUTTON
// =======================================================

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeScreen.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: HomeScreen.borderColor),
          ),
          child: Icon(icon, color: HomeScreen.textDark, size: 21),
        ),
      ),
    );
  }
}

// =======================================================
// METRIC TILE
// =======================================================

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final String title;
  final String value;

  const _MetricTile({
    required this.icon,
    required this.iconColor,
    required this.cardColor,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: iconColor.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: HomeScreen.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// =======================================================
// REMINDER TILE
// =======================================================

class _ReminderTile extends StatelessWidget {
  final dynamic reminder;

  const _ReminderTile({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final now = TimeOfDay.now();
    final reminderTime = reminder.time;

    final nowMinutes = now.hour * 60 + now.minute;
    final reminderMinutes = reminderTime.hour * 60 + reminderTime.minute;

    final String status;
    final Color statusColor;
    final Color statusBackground;

    if (reminderMinutes < nowMinutes) {
      status = 'Terlewat';
      statusColor = const Color(0xFFAA5555);
      statusBackground = const Color(0xFFFFEEEE);
    } else if (reminderMinutes <= nowMinutes + 30) {
      status = 'Sebentar lagi';
      statusColor = HomeScreen.primaryDark;
      statusBackground = const Color(0xFFFFE8E9);
    } else {
      status = 'Akan datang';
      statusColor = HomeScreen.primary;
      statusBackground = const Color(0xFFFFF1F1);
    }

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE6E6), Color(0xFFFFF1F1)],
            ),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.medication_rounded,
            color: HomeScreen.primary,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                reminder.medicationName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: HomeScreen.textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 12,
                    color: HomeScreen.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    reminder.time.format(context),
                    style: const TextStyle(
                      color: HomeScreen.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: statusBackground,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: statusColor,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

// =======================================================
// NAVIGATION TILE
// =======================================================

class _NavigationTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavigationTile({
    required this.icon,
    required this.iconColor,
    required this.cardColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeScreen.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomeScreen.borderColor),
            boxShadow: [
              BoxShadow(
                color: HomeScreen.primaryDark.withOpacity(0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: HomeScreen.textDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: HomeScreen.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: cardColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: iconColor,
                  size: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =======================================================
// EMPTY CARD
// =======================================================

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final String title;
  final String message;

  const _EmptyCard({
    required this.icon,
    required this.iconColor,
    required this.cardColor,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: BoxDecoration(
        color: HomeScreen.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: HomeScreen.borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: HomeScreen.textDark,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: HomeScreen.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ServiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFF1E3E4),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD94F50).withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEEEE),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFFD94F50),
                  size: 22,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF302629),
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF918488),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
