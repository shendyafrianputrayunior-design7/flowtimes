
import 'package:flutter/material.dart';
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

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isSigningOut = false;

  static const _settings = [
    {
      'icon': Icons.notifications,
      'label': 'Reminders & notifications',
      'value': 'On',
      'action': 'reminders',
      'todo':
      'OS local-notification prefs still open; schedules live on Reminders screen',
    },
    {
      'icon': Icons.shield,
      'label': 'Privacy & data sharing',
      'value': 'Managed',
      'todo':
      'surface share-token / caregiver scopes UI; backend rules already user-scoped',
    },
    {
      'icon': Icons.language,
      'label': 'Language',
      'value': 'English',
      'todo':
      'add locale picker + flutter_localizations; app is English-only today',
    },
  ];

  @override
  Widget build(BuildContext context) {
    void back() => ref.read(screenProvider.notifier).go('home');

    final user = ref.watch(userProfileProvider);
    final meds = ref.watch(medicationsProvider);

    // Accessibility settings from Riverpod
    final accessibilityAsync = ref.watch(accessibilityProvider);

    final accessibility =
        accessibilityAsync.value ?? const AccessibilitySettings();

    final textSize = accessibility.textSize;
    final highContrast = accessibility.highContrast;

    final conditions = meds
        .map((m) => m.condition.trim())
        .where((c) => c.isNotEmpty && c != '—')
        .toSet()
        .toList();

    return Column(
      children: [
        TopBar(
          title: 'My Profile',
          onBack: back,
          rightIcon: Icons.edit,
          onRight: () => _showEditProfileSheet(context, ref, user),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile header card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [red600, red700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: red600.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: Text(
                                user.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${user.age} years · ${user.bloodType} · ${user.height}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: red100,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Patient ID · ${user.patientId}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: red100,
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
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Colors.white24),
                          ),
                        ),
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            _StatPill(value: user.hba1c, label: 'HBA1C'),
                            _StatPill(value: user.bpAvg, label: 'BP AVG'),
                            _StatPill(value: user.weight, label: 'WEIGHT'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Phone number
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const IconCircle(icon: Icons.phone),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Phone number',
                              style: TextStyle(
                                fontSize: 11,
                                color: slate400,
                              ),
                            ),
                            Text(
                              user.phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: slate900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Quick-access feature tiles
                Row(
                  children: [
                    _FeatureTile(
                      icon: Icons.people,
                      label: 'Caregivers',
                      onTap: () =>
                          ref.read(screenProvider.notifier).go('caregivers'),
                    ),
                    const SizedBox(width: 12),
                    _FeatureTile(
                      icon: Icons.bar_chart,
                      label: 'Metrics',
                      onTap: () =>
                          ref.read(screenProvider.notifier).go('metrics'),
                    ),
                    const SizedBox(width: 12),
                    _FeatureTile(
                      icon: Icons.emergency,
                      label: 'Emergency',
                      onTap: () =>
                          ref.read(screenProvider.notifier).go('emergency'),
                    ),
                    const SizedBox(width: 12),
                    _FeatureTile(
                      icon: Icons.alarm,
                      label: 'Reminders',
                      onTap: () =>
                          ref.read(screenProvider.notifier).go('reminders'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                const Text(
                  'Conditions',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),

                if (conditions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'No conditions yet — they appear from your medications.',
                      style: TextStyle(
                        fontSize: 13,
                        color: slate400,
                      ),
                    ),
                  )
                else
                  ...conditions.map(
                        (name) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: red100),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const IconCircle(icon: Icons.monitor_heart),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: slate900,
                              ),
                            ),
                          ),
                          const TagChip(label: 'Active'),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 8),
                const Text(
                  'Allergies',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),

                if (user.allergies.isEmpty)
                  const Text(
                    'None recorded',
                    style: TextStyle(
                      fontSize: 13,
                      color: slate400,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: user.allergies
                        .map((a) => TagChip(label: a, rose: true))
                        .toList(),
                  ),

                const SizedBox(height: 20),
                const Text(
                  'Emergency contact',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const IconCircle(icon: Icons.phone),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.emergencyContact.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: slate900,
                              ),
                            ),
                            Text(
                              '${user.emergencyContact.relation} · ${user.emergencyContact.phone}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: slate400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Call emergency contact',
                        child: GestureDetector(
                          onTap: () async {
                            final phone =
                            user.emergencyContact.phone.trim();

                            final cleaned = phone.replaceAll(
                              RegExp(r'[^0-9+]'),
                              '',
                            );

                            if (cleaned.isEmpty || cleaned == '—') {
                              ref
                                  .read(toastProvider.notifier)
                                  .show('Emergency phone number is not set');
                              return;
                            }

                            try {
                              final launched = await launchUrl(
                                Uri(scheme: 'tel', path: cleaned),
                              );

                              if (!launched && context.mounted) {
                                ref
                                    .read(toastProvider.notifier)
                                    .show('No dialer available for "$phone"');
                              }
                            } catch (error) {
                              debugPrint(
                                '[FlowTime][Profile] call failed: $error',
                              );

                              if (context.mounted) {
                                ref
                                    .read(toastProvider.notifier)
                                    .show('Unable to open phone app');
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: red600,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Text(
                              'Call',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Accessibility Settings - SDG 10
                const Text(
                  'Accessibility Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.accessibility_new_rounded,
                            color: red600,
                            size: 24,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Make FlowTime easier to use',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: slate900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Adjust text size and contrast to improve readability.',
                        style: TextStyle(
                          fontSize: 12,
                          color: slate500,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Text size',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: slate900,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Text size connected to Riverpod
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'Small',
                              label: Text('A− Small'),
                            ),
                            ButtonSegment(
                              value: 'Normal',
                              label: Text('A Normal'),
                            ),
                            ButtonSegment(
                              value: 'Large',
                              label: Text('A+ Large'),
                            ),
                          ],
                          selected: {textSize},
                          onSelectionChanged: (values) {
                            ref
                                .read(accessibilityProvider.notifier)
                                .setTextSize(values.first);
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Accessibility preview
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: highContrast ? Colors.black : red50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: highContrast ? Colors.black : red100,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Preview',
                              style: TextStyle(
                                fontSize: textSize == 'Small'
                                    ? 11
                                    : textSize == 'Large'
                                    ? 16
                                    : 13,
                                color: highContrast
                                    ? Colors.white
                                    : red700,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Health information is important for everyone.',
                              style: TextStyle(
                                fontSize: textSize == 'Small'
                                    ? 12
                                    : textSize == 'Large'
                                    ? 20
                                    : 15,
                                height: 1.5,
                                color: highContrast
                                    ? Colors.white
                                    : slate900,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // High contrast connected to Riverpod
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: red600,
                        title: const Text(
                          'High contrast',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: slate900,
                          ),
                        ),
                        subtitle: const Text(
                          'Use stronger colors for better readability.',
                          style: TextStyle(
                            fontSize: 11,
                            color: slate500,
                          ),
                        ),
                        value: highContrast,
                        onChanged: (value) {
                          ref
                              .read(accessibilityProvider.notifier)
                              .setHighContrast(value);
                        },
                      ),

                      const SizedBox(height: 4),
                      const Text(
                        'Supporting inclusive access — SDG 10.',
                        style: TextStyle(
                          fontSize: 11,
                          color: slate500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                const Text(
                  'Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),

                ..._settings.map(
                      (s) => GestureDetector(
                    onTap: () {
                      final label = s['label']! as String;
                      final todo = s['todo']! as String;
                      final action = s['action'] as String?;

                      if (action == 'reminders') {
                        debugPrint('[FlowTime][TODO] $label — $todo');
                        ref.read(screenProvider.notifier).go('reminders');
                        return;
                      }

                      ref.read(toastProvider.notifier).showUnfinished(
                        label,
                        detail: todo,
                        userMessage: '$label — not available yet',
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: red100),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          IconCircle(icon: s['icon'] as IconData),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s['label']! as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: slate900,
                              ),
                            ),
                          ),
                          Text(
                            s['value']! as String,
                            style: const TextStyle(
                              fontSize: 12,
                              color: slate400,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right,
                            size: 14,
                            color: slate300,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Sign out
                GestureDetector(
                  onTap: _isSigningOut ? null : _confirmSignOut,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: red100),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout,
                          size: 16,
                          color: red500,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isSigningOut ? 'Signing out...' : 'Sign out',
                          style: const TextStyle(
                            color: red500,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Are you sure you want to sign out of FlowTime?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Sign out',
              style: TextStyle(color: red600),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || _isSigningOut) return;

    setState(() => _isSigningOut = true);

    try {
      await ref.read(authProvider.notifier).logout();

      if (!mounted) return;

      ref.read(screenProvider.notifier).go('home');
    } catch (error, stackTrace) {
      debugPrint(
        '[FlowTime][Profile] sign out failed: $error\n$stackTrace',
      );

      if (!mounted) return;

      setState(() => _isSigningOut = false);

      ref
          .read(toastProvider.notifier)
          .show('Could not sign out. Try again.');
    }
  }

  void _showEditProfileSheet(
      BuildContext context,
      WidgetRef ref,
      UserProfile user,
      ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfileSheet(user: user),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.user});

  final UserProfile user;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _bloodTypeCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _hba1cCtrl;
  late final TextEditingController _bpAvgCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _allergiesCtrl;
  late final TextEditingController _emergencyNameCtrl;
  late final TextEditingController _emergencyRelationCtrl;
  late final TextEditingController _emergencyPhoneCtrl;

  bool _isSaving = false;

  String _editable(String value) => value == '—' ? '' : value;

  @override
  void initState() {
    super.initState();

    final user = widget.user;

    _nameCtrl = TextEditingController(
      text: user.name == 'User' ? '' : user.name,
    );
    _phoneCtrl = TextEditingController(text: _editable(user.phone));
    _ageCtrl = TextEditingController(
      text: user.age <= 0 ? '' : '${user.age}',
    );
    _bloodTypeCtrl = TextEditingController(
      text: _editable(user.bloodType),
    );
    _heightCtrl = TextEditingController(text: _editable(user.height));
    _hba1cCtrl = TextEditingController(text: _editable(user.hba1c));
    _bpAvgCtrl = TextEditingController(text: _editable(user.bpAvg));
    _weightCtrl = TextEditingController(text: _editable(user.weight));
    _allergiesCtrl = TextEditingController(
      text: user.allergies.join(', '),
    );
    _emergencyNameCtrl = TextEditingController(
      text: _editable(user.emergencyContact.name),
    );
    _emergencyRelationCtrl = TextEditingController(
      text: _editable(user.emergencyContact.relation),
    );
    _emergencyPhoneCtrl = TextEditingController(
      text: _editable(user.emergencyContact.phone),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _bloodTypeCtrl.dispose();
    _heightCtrl.dispose();
    _hba1cCtrl.dispose();
    _bpAvgCtrl.dispose();
    _weightCtrl.dispose();
    _allergiesCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyRelationCtrl.dispose();
    _emergencyPhoneCtrl.dispose();

    super.dispose();
  }

  String _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? '—' : value;
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);

    try {
      await ref.read(userProfileEditorProvider.notifier).save(
        widget.user,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        age: _ageCtrl.text.trim().isEmpty
            ? 0
            : int.parse(_ageCtrl.text.trim()),
        bloodType: _optional(_bloodTypeCtrl),
        height: _optional(_heightCtrl),
        hba1c: _optional(_hba1cCtrl),
        bpAvg: _optional(_bpAvgCtrl),
        weight: _optional(_weightCtrl),
        allergies: _allergiesCtrl.text
            .split(',')
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList(),
        emergencyName: _optional(_emergencyNameCtrl),
        emergencyRelation: _optional(_emergencyRelationCtrl),
        emergencyPhone: _optional(_emergencyPhoneCtrl),
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      ref.read(toastProvider.notifier).show('Profile saved');
    } catch (error, stackTrace) {
      debugPrint(
        '[FlowTime][Profile] save failed: $error\n$stackTrace',
      );

      if (!mounted) return;

      ref.read(toastProvider.notifier).show('Could not save profile');

      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: slate200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Text(
                  'Edit profile',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 16),
                _InputField(
                  controller: _nameCtrl,
                  label: 'Full name',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                _InputField(
                  controller: _phoneCtrl,
                  label: 'Phone number',
                  keyboardType: TextInputType.phone,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _InputField(
                        controller: _ageCtrl,
                        label: 'Age',
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }

                          final age = int.tryParse(value.trim());

                          if (age == null || age < 1 || age > 120) {
                            return 'Use 1–120';
                          }

                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InputField(
                        controller: _bloodTypeCtrl,
                        label: 'Blood type',
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _InputField(
                        controller: _heightCtrl,
                        label: 'Height',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InputField(
                        controller: _weightCtrl,
                        label: 'Weight',
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _InputField(
                        controller: _hba1cCtrl,
                        label: 'HbA1c',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InputField(
                        controller: _bpAvgCtrl,
                        label: 'BP average',
                      ),
                    ),
                  ],
                ),
                _InputField(
                  controller: _allergiesCtrl,
                  label: 'Allergies (comma separated)',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Emergency contact',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),
                _InputField(
                  controller: _emergencyNameCtrl,
                  label: 'Name',
                ),
                Row(
                  children: [
                    Expanded(
                      child: _InputField(
                        controller: _emergencyRelationCtrl,
                        label: 'Relation',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InputField(
                        controller: _emergencyPhoneCtrl,
                        label: 'Phone',
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red600,
                      disabledBackgroundColor: red100,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Save profile',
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
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: red700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: validator,
            cursorColor: red600,
            decoration: InputDecoration(
              errorStyle: const TextStyle(fontSize: 10),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: red600,
                  width: 1.5,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: slate200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: slate200),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String value;
  final String label;

  const _StatPill({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: red100,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: red100),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 22,
                color: red600,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: slate700,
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
