import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

const kBg = Color(0xFF0A0505);
const kSurface = Color(0xFF160808);
const kSurface2 = Color(0xFF200A0A);
const kRed = Color(0xFFC4172C);
const kGold = Color(0xFFD8A53D);
const kText = Color(0xFFF3E7E7);
const kTextDim = Color(0xFFB98E8E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  runApp(const FreeGamesApp());
}

class FreeGamesApp extends StatelessWidget {
  const FreeGamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Free Games',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kRed, secondary: kGold, surface: kSurface),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSurface2,
          labelStyle: const TextStyle(color: kTextDim),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: kGold.withOpacity(.25)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: kGold.withOpacity(.25)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kGold),
          ),
        ),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: kRed)));
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return HomeScreen(user: user);
      },
    );
  }
}

/* ----------------------------- تسجيل الدخول ----------------------------- */

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false;
  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _translate(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'هذا البريد مستخدم مسبقا';
      case 'invalid-email':
        return 'صيغة البريد غير صحيحة';
      case 'weak-password':
        return 'كلمة المرور ضعيفة جدا (6 أحرف على الأقل)';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد أو كلمة المرور غير صحيحة';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت';
      case 'too-many-requests':
        return 'محاولات كثيرة، حاول لاحقا';
      default:
        return 'حدث خطأ ($code)';
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pass = _pass.text;
    final name = _name.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'اكتب البريد وكلمة المرور');
      return;
    }
    if (_signup && name.isEmpty) {
      setState(() => _error = 'الاسم مطلوب');
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      if (_signup) {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: pass);
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'name': name,
          'email': email,
          'points': 0,
          'banned': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _translate(e.code));
    } catch (e) {
      setState(() => _error = 'حدث خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Icon(Icons.sports_esports, size: 72, color: kGold),
                  const SizedBox(height: 8),
                  const Text('Free Games',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: kText)),
                  const SizedBox(height: 4),
                  const Text('اجمع النقاط واستبدلها بشحن ألعابك',
                      style: TextStyle(color: kTextDim)),
                  const SizedBox(height: 28),
                  if (_signup) ...[
                    TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم')),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'البريد الإلكتروني'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'كلمة المرور'),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(_error, style: const TextStyle(color: Color(0xFFD8363F))),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: kRed,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_signup ? 'إنشاء حساب' : 'دخول',
                              style: const TextStyle(fontSize: 17)),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                              _signup = !_signup;
                              _error = '';
                            }),
                    child: Text(_signup ? 'عندي حساب، تسجيل دخول' : 'ما عندي حساب، إنشاء حساب جديد',
                        style: const TextStyle(color: kGold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ----------------------------- الرئيسية ----------------------------- */

String formatNumber(num n) {
  final s = n.toInt().toString();
  return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
}

class HomeScreen extends StatelessWidget {
  final User user;
  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: const Text('Free Games'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ref.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذر تحميل البيانات:\n${snap.error}',
                    textAlign: TextAlign.center, style: const TextStyle(color: kTextDim)),
              ),
            );
          }
          final d = snap.data?.data() ?? {};
          final name = (d['name'] as String?) ?? (user.email ?? '').split('@').first;
          final points = (d['points'] as num?) ?? 0;
          final banned = d['banned'] == true;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kSurface, kSurface2]),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kGold.withOpacity(.25)),
                ),
                child: Column(
                  children: [
                    Text('أهلا $name', style: const TextStyle(fontSize: 18, color: kText)),
                    const SizedBox(height: 10),
                    const Text('نقاطك', style: TextStyle(color: kTextDim)),
                    Text(formatNumber(points),
                        style: const TextStyle(
                            fontSize: 44, fontWeight: FontWeight.bold, color: kGold)),
                  ],
                ),
              ),
              if (banned) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x33D8363F),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('تم تقييد حسابك مؤقتا بسبب نشاط مشبوه، تواصل مع الدعم'),
                ),
              ],
              const SizedBox(height: 16),
              const _SoonTile(icon: Icons.casino, title: 'عجلة الحظ'),
              const _SoonTile(icon: Icons.play_circle_fill, title: 'مشاهدة إعلان'),
              const _SoonTile(icon: Icons.redeem, title: 'استبدال النقاط'),
              const _SoonTile(icon: Icons.emoji_events, title: 'البطولات'),
              const _SoonTile(icon: Icons.support_agent, title: 'الدعم'),
            ],
          );
        },
      ),
    );
  }
}

class _SoonTile extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SoonTile({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kGold.withOpacity(.15)),
      ),
      child: ListTile(
        leading: Icon(icon, color: kRed),
        title: Text(title),
        trailing: const Text('قريبا', style: TextStyle(color: kTextDim)),
      ),
    );
  }
}
