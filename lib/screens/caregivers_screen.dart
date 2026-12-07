import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/providers.dart';
import '../widgets/shared_widgets.dart';

// Warna tema FlowTime
const Color red50 = Color(0xFFFEF2F2);
const Color red100 = Color(0xFFFECACA);
const Color red600 = Color(0xFFDC2626);
const Color red700 = Color(0xFFB91C1C);

class CaregiversScreen extends ConsumerWidget {
  const CaregiversScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final caregivers = ref.watch(caregiversProvider);

    void back() => ref.read(screenProvider.notifier).go('profile');

    return Column(
      children: [
        TopBar(
          title: 'Caregivers',
          onBack: back,
          rightIcon: Icons.person_add,
          onRight: () => _showAddDialog(context, ref),
        ),
        Expanded(
          child: caregivers.isEmpty
              ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 52,
                  color: red100,
                ),
                SizedBox(height: 12),
                Text(
                  'No caregivers added',
                  style: TextStyle(
                    color: slate400,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
              : ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: caregivers.length,
            separatorBuilder: (_, _) =>
            const SizedBox(height: 12),
            itemBuilder: (_, i) =>
                _CaregiverCard(caregiver: caregivers[i]),
          ),
        ),
      ],
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final relationCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    CaregiverRole role = CaregiverRole.viewOnly;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: slate200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Add Caregiver',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Add someone to help manage your care.',
                  style: TextStyle(
                    fontSize: 12,
                    color: slate400,
                  ),
                ),
                const SizedBox(height: 20),
                _SheetField(
                  ctrl: nameCtrl,
                  label: 'Name',
                  hint: 'e.g. Grace Mugisha',
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 14),
                _SheetField(
                  ctrl: relationCtrl,
                  label: 'Relation',
                  hint: 'e.g. Spouse',
                  icon: Icons.people_outline,
                ),
                const SizedBox(height: 14),
                _SheetField(
                  ctrl: phoneCtrl,
                  label: 'Phone',
                  hint: '+250 788 000 000',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Access level',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: red700,
                  ),
                ),
                const SizedBox(height: 7),
                DropdownButtonFormField<CaregiverRole>(
                  initialValue: role,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: slate200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: slate200),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: red600,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: CaregiverRole.values.map((r) {
                    const labels = {
                      CaregiverRole.fullAccess: 'Full access',
                      CaregiverRole.viewOnly: 'View only',
                      CaregiverRole.medsOnly: 'Meds only',
                    };

                    return DropdownMenuItem(
                      value: r,
                      child: Text(
                        labels[r]!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: slate900,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setS(() => role = v);
                    }
                  },
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) {
                        ref
                            .read(toastProvider.notifier)
                            .show('Please enter caregiver name');
                        return;
                      }

                      ref.read(caregiversProvider.notifier).add(
                        Caregiver(
                          id: DateTime.now()
                              .millisecondsSinceEpoch
                              .toString(),
                          name: nameCtrl.text.trim(),
                          relation: relationCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          role: role,
                        ),
                      );

                      Navigator.pop(ctx);

                      ref
                          .read(toastProvider.notifier)
                          .show('Caregiver added');

                      nameCtrl.dispose();
                      relationCtrl.dispose();
                      phoneCtrl.dispose();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red600,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50),
                      ),
                    ),
                    child: const Text(
                      'Add caregiver',
                      style: TextStyle(
                        fontSize: 14,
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
    ).whenComplete(() {
      nameCtrl.dispose();
      relationCtrl.dispose();
      phoneCtrl.dispose();
    });
  }
}

class _CaregiverCard extends ConsumerWidget {
  final Caregiver caregiver;

  const _CaregiverCard({
    required this.caregiver,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleColors = {
      CaregiverRole.fullAccess: red600,
      CaregiverRole.viewOnly: slate500,
      CaregiverRole.medsOnly: const Color(0xFFD97706),
    };

    final roleColor = roleColors[caregiver.role] ?? slate500;

    final initials = caregiver.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: red100),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: red50,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: red700,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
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
                      caregiver.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: slate900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        caregiver.relation,
                        caregiver.phone,
                      ].where((value) => value.trim().isNotEmpty).join(' · '),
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
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    caregiver.roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: roleColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<CaregiverRole>(
                    initialValue: caregiver.role,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Access level',
                      labelStyle: TextStyle(
                        fontSize: 11,
                        color: slate400,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                    ),
                    items: CaregiverRole.values.map((r) {
                      const labels = {
                        CaregiverRole.fullAccess: 'Full access',
                        CaregiverRole.viewOnly: 'View only',
                        CaregiverRole.medsOnly: 'Meds only',
                      };

                      return DropdownMenuItem(
                        value: r,
                        child: Text(
                          labels[r]!,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(caregiversProvider.notifier)
                            .updateRole(caregiver.id, v);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Notify',
                  style: TextStyle(
                    fontSize: 11,
                    color: slate500,
                  ),
                ),
                Switch(
                  value: caregiver.notificationsEnabled,
                  activeThumbColor: red600,
                  onChanged: (_) => ref
                      .read(caregiversProvider.notifier)
                      .toggleNotifications(caregiver.id),
                ),
                IconButton(
                  tooltip: 'Remove caregiver',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _confirmRemove(context, ref),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: slate400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Remove caregiver?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: slate900,
          ),
        ),
        content: Text(
          'Remove ${caregiver.name} from your caregivers list?',
          style: const TextStyle(
            fontSize: 13,
            color: slate500,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: slate500),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(caregiversProvider.notifier)
                  .remove(caregiver.id);

              Navigator.pop(dialogContext);

              ref
                  .read(toastProvider.notifier)
                  .show('Caregiver removed');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: red600,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;

  const _SheetField({
    required this.ctrl,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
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
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
          style: const TextStyle(
            fontSize: 13,
            color: slate900,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 12,
              color: slate400,
            ),
            prefixIcon: Icon(
              icon,
              size: 19,
              color: red600,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: slate200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: slate200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: red600,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }
}