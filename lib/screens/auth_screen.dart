
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/auth_errors.dart';
import '../widgets/shared_widgets.dart';

class AuthScreen extends ConsumerStatefulWidget {
const AuthScreen({super.key});

@override
ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
bool _isLogin = true;
bool _showPw = false;
bool _showConfirmPw = false;
bool _busy = false;

final _fullNameCtrl = TextEditingController();
final _phoneCtrl = TextEditingController();
final _emailCtrl = TextEditingController();
final _passwordCtrl = TextEditingController();
final _confirmCtrl = TextEditingController();

// Tema FlowTime: merah, putih, dan abu-abu netral.
static const Color red500 = Color(0xFFEF4444);
static const Color red600 = Color(0xFFDC2626);
static const Color red700 = Color(0xFFB91C1C);
static const Color neutralBg = Color(0xFFF3F4F6);

@override
void dispose() {
_fullNameCtrl.dispose();
_phoneCtrl.dispose();
_emailCtrl.dispose();
_passwordCtrl.dispose();
_confirmCtrl.dispose();
super.dispose();
}

Future<void> _submit() async {
if (_busy) return;

final email = _emailCtrl.text.trim();
final password = _passwordCtrl.text;

if (email.isEmpty || password.isEmpty) {
ref
    .read(toastProvider.notifier)
    .show('Email and password are required');
return;
}

if (!_isLogin && password != _confirmCtrl.text) {
ref.read(toastProvider.notifier).show('Passwords do not match');
return;
}

if (!_isLogin) {
if (_fullNameCtrl.text.trim().isEmpty) {
ref.read(toastProvider.notifier).show('Full name is required');
return;
}

if (_phoneCtrl.text.trim().isEmpty) {
ref.read(toastProvider.notifier).show('Phone number is required');
return;
}
}

setState(() => _busy = true);

try {
if (_isLogin) {
await ref.read(authProvider.notifier).login(email, password);
} else {
await ref.read(authProvider.notifier).register(
email: email,
password: password,
fullName: _fullNameCtrl.text,
phone: _phoneCtrl.text,
);

ref
    .read(toastProvider.notifier)
    .show('Account created — you are signed in');
}
} catch (e) {
ref.read(toastProvider.notifier).show(AuthErrorMapper.message(e));
} finally {
if (mounted) {
setState(() => _busy = false);
}
}
}

Future<void> _social(Future<void> Function() action) async {
if (_busy) return;

setState(() => _busy = true);

try {
await action();
} catch (e) {
if (e is AuthCancelledException) return;

ref.read(toastProvider.notifier).show(AuthErrorMapper.message(e));
} finally {
if (mounted) {
setState(() => _busy = false);
}
}
}

@override
Widget build(BuildContext context) {
return Container(
color: const Color(0xFFF7F8FC),
child: SafeArea(
child: SingleChildScrollView(
padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
child: Center(
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 480),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
// HEADER FLOWTIME
Container(
padding: const EdgeInsets.all(24),
decoration: BoxDecoration(
gradient: const LinearGradient(
colors: [
Color(0xFFEF4444),
Color(0xFFDC2626),
Color(0xFFB91C1C),
],
begin: Alignment.topLeft,
end: Alignment.bottomRight,
),
borderRadius: BorderRadius.circular(28),
boxShadow: [
BoxShadow(
color: red600.withValues(alpha: 0.22),
blurRadius: 24,
offset: const Offset(0, 10),
),
],
),
child: Stack(
children: [
Positioned(
right: -15,
top: -25,
child: Icon(
Icons.health_and_safety_rounded,
size: 150,
color: Colors.white.withValues(alpha: 0.10),
),
),
Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Container(
padding: const EdgeInsets.all(9),
decoration: BoxDecoration(
color: Colors.white.withValues(alpha: 0.18),
borderRadius: BorderRadius.circular(13),
),
child: const Icon(
Icons.favorite_rounded,
color: Colors.white,
size: 25,
),
),
const SizedBox(width: 10),
const Text(
'FlowTime',
style: TextStyle(
color: Colors.white,
fontSize: 25,
fontWeight: FontWeight.w900,
letterSpacing: 0.5,
),
),
],
),
const SizedBox(height: 27),
Text(
_isLogin
? 'Your Health,\nOur Priority.'
    : 'Start Your\nHealthy Journey.',
style: const TextStyle(
color: Colors.white,
fontSize: 27,
height: 1.2,
fontWeight: FontWeight.w900,
),
),
const SizedBox(height: 10),
Text(
_isLogin
? 'Manage your health journey with FlowTime.'
    : 'Create an account and take control of your health.',
style: TextStyle(
color: Colors.white.withValues(alpha: 0.85),
fontSize: 12,
height: 1.5,
),
),
const SizedBox(height: 12),
Row(
children: [
const Icon(
Icons.verified_user_rounded,
size: 15,
color: Colors.white,
),
const SizedBox(width: 6),
Text(
'Your health matters. Every moment.',
style: TextStyle(
color: Colors.white.withValues(alpha: 0.9),
fontSize: 11,
fontWeight: FontWeight.w600,
),
),
],
),
],
),
],
),
),

const SizedBox(height: 25),

// FORM CARD
Container(
padding: const EdgeInsets.all(23),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(25),
border: Border.all(
color: const Color(0xFFEEEEF2),
),
boxShadow: [
BoxShadow(
color: Colors.black.withValues(alpha: 0.045),
blurRadius: 22,
offset: const Offset(0, 7),
),
],
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
// LOGIN / SIGN UP TAB
Container(
padding: const EdgeInsets.all(5),
decoration: BoxDecoration(
color: const Color(0xFFF3F4F6),
borderRadius: BorderRadius.circular(16),
),
child: Row(
children: [
_tabBtn(
'Login',
_isLogin,
() => setState(() => _isLogin = true),
),
_tabBtn(
'Sign up',
!_isLogin,
() => setState(() => _isLogin = false),
),
],
),
),

const SizedBox(height: 25),

Text(
_isLogin ? 'Welcome Back!' : 'Create Account',
style: const TextStyle(
fontSize: 23,
fontWeight: FontWeight.w900,
color: Color(0xFF1F2937),
),
textAlign: TextAlign.center,
),

const SizedBox(height: 7),

Text(
_isLogin
? 'Please enter your details to continue.'
    : 'Fill in your details to get started.',
textAlign: TextAlign.center,
style: const TextStyle(
color: Color(0xFF9CA3AF),
fontSize: 12,
),
),

const SizedBox(height: 26),

if (!_isLogin) ...[
_Field(
label: 'Full name',
placeholder: 'Enter your full name',
icon: Icons.person_outline_rounded,
controller: _fullNameCtrl,
),
const SizedBox(height: 17),
_Field(
label: 'Phone number',
placeholder: 'Enter your phone number',
icon: Icons.phone_outlined,
keyboardType: TextInputType.phone,
controller: _phoneCtrl,
),
const SizedBox(height: 17),
],

_Field(
label: 'Email address',
placeholder: 'Enter your email',
icon: Icons.mail_outline_rounded,
keyboardType: TextInputType.emailAddress,
controller: _emailCtrl,
),

const SizedBox(height: 17),

_Field(
label: 'Password',
placeholder: 'Enter your password',
icon: Icons.lock_outline_rounded,
obscure: !_showPw,
suffixIcon: _showPw
? Icons.visibility_off_outlined
    : Icons.visibility_outlined,
onSuffixTap: () {
setState(() => _showPw = !_showPw);
},
controller: _passwordCtrl,
),

if (_isLogin) ...[
const SizedBox(height: 5),
Align(
alignment: Alignment.centerRight,
child: TextButton(
onPressed: _busy
? null
    : () {
Navigator.pushNamed(
context,
'/forgot-password',
);
},
child: const Text(
'Forgot Password?',
style: TextStyle(
color: red600,
fontSize: 12,
fontWeight: FontWeight.w700,
),
),
),
),
],

if (!_isLogin) ...[
const SizedBox(height: 17),
_Field(
label: 'Confirm password',
placeholder: 'Re-enter your password',
icon: Icons.lock_outline_rounded,
obscure: !_showConfirmPw,
suffixIcon: _showConfirmPw
? Icons.visibility_off_outlined
    : Icons.visibility_outlined,
onSuffixTap: () {
setState(
() => _showConfirmPw = !_showConfirmPw,
);
},
controller: _confirmCtrl,
),
],

const SizedBox(height: 25),

// MAIN BUTTON
SizedBox(
height: 54,
child: ElevatedButton(
onPressed: _busy ? null : _submit,
style: ElevatedButton.styleFrom(
backgroundColor: red600,
foregroundColor: Colors.white,
disabledBackgroundColor: red700,
elevation: 5,
shadowColor: red600.withValues(alpha: 0.3),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(15),
),
),
child: _busy
? const SizedBox(
height: 22,
width: 22,
child: CircularProgressIndicator(
color: Colors.white,
strokeWidth: 2.5,
),
)
    : Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Text(
_isLogin ? 'Login' : 'Create Account',
style: const TextStyle(
fontSize: 15,
fontWeight: FontWeight.w800,
),
),
const SizedBox(width: 10),
const Icon(
Icons.arrow_forward_rounded,
size: 19,
),
],
),
),
),

const SizedBox(height: 25),

// DIVIDER
Row(
children: [
const Expanded(
child: Divider(color: slate200),
),
Padding(
padding: const EdgeInsets.symmetric(
horizontal: 12,
),
child: Text(
_isLogin
? 'OR CONTINUE WITH'
    : 'OR SIGN UP WITH',
style: const TextStyle(
fontSize: 10,
color: slate400,
fontWeight: FontWeight.w700,
letterSpacing: 0.8,
),
),
),
const Expanded(
child: Divider(color: slate200),
),
],
),

const SizedBox(height: 20),

// GOOGLE LOGIN
_SocialButton(
enabled: !_busy,
background: Colors.white,
borderColor: const Color(0xFFE5E7EB),
onTap: () => _social(
() => ref
    .read(authProvider.notifier)
    .signInWithGoogle(),
),
child: const Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
_GoogleLogo(),
SizedBox(width: 10),
Text(
'Continue with Google',
style: TextStyle(
color: slate900,
fontSize: 13,
fontWeight: FontWeight.w700,
),
),
],
),
),
],
),
),

const SizedBox(height: 22),

// FOOTER
const Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
Icons.health_and_safety_outlined,
color: Color(0xFF9CA3AF),
size: 15,
),
SizedBox(width: 6),
Text(
'FlowTime • Your health companion',
style: TextStyle(
color: Color(0xFF9CA3AF),
fontSize: 11,
fontWeight: FontWeight.w500,
),
),
],
),
],
),
),
),
),
),
);
}

Widget _tabBtn(String label, bool active, VoidCallback onTap) {
return Expanded(
child: GestureDetector(
onTap: onTap,
child: AnimatedContainer(
duration: const Duration(milliseconds: 250),
curve: Curves.easeInOut,
padding: const EdgeInsets.symmetric(vertical: 13),
decoration: BoxDecoration(
gradient: active
? const LinearGradient(
colors: [
Color(0xFFEF4444),
Color(0xFFDC2626),
],
)
    : null,
borderRadius: BorderRadius.circular(12),
boxShadow: active
? [
BoxShadow(
color: red600.withValues(alpha: 0.2),
blurRadius: 9,
offset: const Offset(0, 3),
),
]
    : [],
),
child: Text(
label,
textAlign: TextAlign.center,
style: TextStyle(
fontSize: 13,
fontWeight: FontWeight.w800,
color: active ? Colors.white : const Color(0xFF6B7280),
),
),
),
),
);
}
}

class _SocialButton extends StatelessWidget {
final bool enabled;
final Color background;
final Color? borderColor;
final VoidCallback onTap;
final Widget child;

const _SocialButton({
required this.enabled,
required this.background,
this.borderColor,
required this.onTap,
required this.child,
});

@override
Widget build(BuildContext context) {
return Opacity(
opacity: enabled ? 1 : 0.6,
child: GestureDetector(
onTap: enabled ? onTap : null,
child: Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(vertical: 14),
decoration: BoxDecoration(
color: background,
borderRadius: BorderRadius.circular(50),
border: borderColor == null
? null
    : Border.all(color: borderColor!),
),
child: child,
),
),
);
}
}

class _GoogleLogo extends StatelessWidget {
const _GoogleLogo();

@override
Widget build(BuildContext context) {
return const SizedBox(
width: 18,
height: 18,
child: CustomPaint(
painter: _GoogleLogoPainter(),
),
);
}
}

class _GoogleLogoPainter extends CustomPainter {
const _GoogleLogoPainter();

@override
void paint(Canvas canvas, Size size) {
final stroke = Paint()
..style = PaintingStyle.stroke
..strokeWidth = size.width * 0.18
..strokeCap = StrokeCap.butt;

final rect = Rect.fromLTWH(
size.width * 0.12,
size.height * 0.12,
size.width * 0.76,
size.height * 0.76,
);

stroke.color = const Color(0xFF4285F4);
canvas.drawArc(rect, -0.4, 1.6, false, stroke);

stroke.color = const Color(0xFF34A853);
canvas.drawArc(rect, 1.2, 1.1, false, stroke);

stroke.color = const Color(0xFFFBBC05);
canvas.drawArc(rect, 2.3, 0.8, false, stroke);

stroke.color = const Color(0xFFEA4335);
canvas.drawArc(rect, 3.1, 1.0, false, stroke);

final bar = Paint()..color = const Color(0xFF4285F4);

canvas.drawRect(
Rect.fromLTWH(
size.width * 0.48,
size.height * 0.42,
size.width * 0.40,
size.height * 0.16,
),
bar,
);
}

@override
bool shouldRepaint(_) => false;
}

class _Field extends StatelessWidget {
final String label;
final String placeholder;
final IconData icon;
final bool obscure;
final IconData? suffixIcon;
final VoidCallback? onSuffixTap;
final TextInputType keyboardType;
final TextEditingController? controller;

const _Field({
required this.label,
required this.placeholder,
required this.icon,
this.obscure = false,
this.suffixIcon,
this.onSuffixTap,
this.keyboardType = TextInputType.text,
this.controller,
});

@override
Widget build(BuildContext context) {
return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
label,
style: const TextStyle(
fontSize: 11,
fontWeight: FontWeight.w700,
color: _AuthScreenState.red700,
),
),
const SizedBox(height: 4),
Container(
decoration: BoxDecoration(
color: Colors.white,
border: Border.all(color: slate200),
borderRadius: BorderRadius.circular(12),
),
padding: const EdgeInsets.symmetric(
horizontal: 12,
vertical: 4,
),
child: Row(
children: [
Icon(icon, size: 16, color: slate400),
const SizedBox(width: 8),
Expanded(
child: TextField(
controller: controller,
obscureText: obscure,
keyboardType: keyboardType,
decoration: InputDecoration(
hintText: placeholder,
hintStyle: const TextStyle(
color: slate300,
fontSize: 13,
),
border: InputBorder.none,
isDense: true,
),
style: const TextStyle(
fontSize: 13,
color: Color(0xFF111827),
),
),
),
if (suffixIcon != null)
GestureDetector(
onTap: onSuffixTap,
child: Icon(
suffixIcon,
size: 16,
color: slate400,
),
),
],
),
),
],
);
}
}