import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/providers.dart';
import '../widgets/shared_widgets.dart';

// Warna tema FlowTime
const Color red50 = Color(0xFFFEF2F2);
const Color red100 = Color(0xFFFECACA);
const Color red500 = Color(0xFFEF4444);
const Color red600 = Color(0xFFDC2626);
const Color red700 = Color(0xFFB91C1C);

class EmergencyAccessScreen extends ConsumerStatefulWidget {
  const EmergencyAccessScreen({super.key});

  @override
  ConsumerState<EmergencyAccessScreen> createState() =>
      _EmergencyAccessScreenState();
}

class _EmergencyAccessScreenState extends ConsumerState<EmergencyAccessScreen> {
  final TextEditingController _codeController = TextEditingController();

  bool _isRedeeming = false;
  bool _isGenerating = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _back() {
    ref.read(screenProvider.notifier).go('profile');
  }

  Future<void> _redeemCode() async {
    final code = _codeController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _showMessage('Enter a valid 6-digit emergency code');
      return;
    }

    setState(() => _isRedeeming = true);

    try {
      await ref.read(emergencyAccessProvider.notifier).redeem(code);

      if (!mounted) return;

      _codeController.clear();
      _showMessage('Emergency access code redeemed successfully');
    } catch (e) {
      if (!mounted) return;
      _showMessage(_friendlyError(e));
    } finally {
      if (mounted) {
        setState(() => _isRedeeming = false);
      }
    }
  }

  Future<void> _generateCode(String scope) async {
    setState(() => _isGenerating = true);

    try {
      await ref.read(emergencyAccessProvider.notifier).generate(scope);

      if (!mounted) return;
      _showMessage('Emergency access code generated');
    } catch (e) {
      if (!mounted) return;
      _showMessage(_friendlyError(e));
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  Future<void> _revokeCode() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Revoke emergency code?'),
        content: const Text(
          'Anyone using this code will no longer be able to redeem it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: red600),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(emergencyAccessProvider.notifier).revoke();

      if (!mounted) return;
      _showMessage('Emergency access code revoked');
    } catch (e) {
      if (!mounted) return;
      _showMessage(_friendlyError(e));
    }
  }

  void _showMessage(String message) {
    ref.read(toastProvider.notifier).show(message);
  }

  String _friendlyError(Object error) {
    final message = error.toString();

    if (message.contains('permission-denied')) {
      return 'You do not have permission to perform this action';
    }

    if (message.contains('not-found')) {
      return 'Invalid emergency access code';
    }

    if (message.contains('already-exists')) {
      return 'An active access grant already exists';
    }

    if (message.contains('deadline-exceeded')) {
      return 'The request timed out. Please try again';
    }

    if (message.contains('resource-exhausted')) {
      return 'Too many attempts. Please try again later';
    }

    if (message.contains('failed-precondition')) {
      return 'This code has expired or has already been used';
    }

    return 'Operation failed. Please try again';
  }

  String _formatExpiry(DateTime dateTime) {
    final difference = dateTime.difference(DateTime.now());
    final minutes = difference.inMinutes;

    if (minutes <= 0) return 'Expired';
    if (minutes < 60) return 'in ${minutes}m';

    final hours = difference.inHours;
    final remainingMinutes = minutes % 60;

    return 'in ${hours}h ${remainingMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final code = ref.watch(emergencyAccessProvider);
    final user = ref.watch(userProfileProvider);

    return Column(
      children: [
        TopBar(
          title: 'Emergency Access',
          onBack: _back,
          rightIcon: Icons.info_outline,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Critical medical information
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: red50,
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emergency, color: red600, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Critical Medical Info',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: red700,
                              ),
                            ),
                            Text(
                              '${user.bloodType} · Allergies: ${user.allergies.join(', ')}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: slate700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Redeem emergency code
                const Text(
                  'Redeem Emergency Code',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter a 6-digit code provided by a patient to request emergency medical record access.',
                  style: TextStyle(fontSize: 13, color: slate500, height: 1.5),
                ),
                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: red100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 10,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '000000',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                            letterSpacing: 10,
                          ),
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: red600,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: red600,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isRedeeming ? null : _redeemCode,
                          icon: _isRedeeming
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.verified_user),
                          label: Text(
                            _isRedeeming
                                ? 'Verifying...'
                                : 'Redeem Access Code',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: red600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Generate or display owner's code
                const Text(
                  'Your Emergency Access',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Generate a temporary code that a first responder or ER doctor can use to request access to your records.',
                  style: TextStyle(fontSize: 13, color: slate500, height: 1.5),
                ),
                const SizedBox(height: 16),

                if (code != null && !code.isExpired) ...[
                  _buildActiveCode(code),
                ] else ...[
                  if (_isGenerating)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(color: red600),
                      ),
                    )
                  else ...[
                    _ScopeButton(
                      label: 'Summary only',
                      subtitle:
                          'Blood type, allergies, conditions, current meds',
                      icon: Icons.summarize,
                      onTap: () => _generateCode('summary'),
                    ),
                    const SizedBox(height: 10),
                    _ScopeButton(
                      label: 'Full records',
                      subtitle:
                          'Complete medical history, documents, lab results',
                      icon: Icons.folder_open,
                      onTap: () => _generateCode('full'),
                    ),
                  ],
                ],

                const SizedBox(height: 28),

                // Emergency contacts
                const Text(
                  'Emergency Contacts',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slate900,
                  ),
                ),
                const SizedBox(height: 10),

                _ContactTile(
                  name: user.emergencyContact.name,
                  subtitle:
                      '${user.emergencyContact.relation} · ${user.emergencyContact.phone}',
                  icon: Icons.person,
                  onCall: () async {
                    final phone = user.emergencyContact.phone;
                    final cleaned = phone.trim().replaceAll(
                      RegExp(r'[^\d+]'),
                      '',
                    );

                    final ok =
                        cleaned.isNotEmpty &&
                        cleaned != '—' &&
                        await launchUrl(Uri(scheme: 'tel', path: cleaned));

                    if (!ok && mounted) {
                      _showMessage('No dialer available for "$phone"');
                    }
                  },
                ),

                const SizedBox(height: 8),

                _ContactTile(
                  name: 'Emergency Services',
                  subtitle: 'Call 112',
                  icon: Icons.local_hospital,
                  onCall: () async {
                    final ok = await launchUrl(Uri(scheme: 'tel', path: '112'));

                    if (!ok && mounted) {
                      _showMessage('No dialer available for 112');
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveCode(dynamic code) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [red600, red700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: red600.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'ACTIVE ACCESS CODE',
            style: TextStyle(fontSize: 11, color: red100, letterSpacing: 1),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              code.code,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 8,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Scope: ${code.scope == 'full' ? 'Full records' : 'Summary only'}',
            style: const TextStyle(fontSize: 12, color: red100),
          ),
          Text(
            'Expires: ${_formatExpiry(code.expiresAt)}',
            style: const TextStyle(fontSize: 12, color: red100),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code.code));

                    if (!mounted) return;
                    _showMessage('Code copied to clipboard');
                  },
                  icon: const Icon(Icons.copy, size: 14),
                  label: const Text('Copy'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white24,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: _revokeCode,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Revoke',
                    style: TextStyle(fontWeight: FontWeight.w700),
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

class _ScopeButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ScopeButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: red100),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: red50,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: red600),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: slate900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: slate400),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: slate300),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onCall;

  const _ContactTile({
    required this.name,
    required this.subtitle,
    required this.icon,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: red100),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: red50,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: red700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: slate900,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: slate400),
                ),
              ],
            ),
          ),
          if (onCall != null) ...[
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: onCall,
              style: ElevatedButton.styleFrom(
                backgroundColor: red600,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
              child: const Text(
                'Call',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
