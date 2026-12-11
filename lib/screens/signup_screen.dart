import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Import paths apne project ke hisaab se check karein
import '../services/firestore_service.dart';
import '../services/referral_prefs.dart';

// Image ka original size (background ka aspect ratio)
const double _designW = 820;
const double _designH = 1456;

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _userCtrl.dispose();
    super.dispose();
  }

  void _show(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _signUp() async {
    if (_loading) return;

    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final username = _userCtrl.text.trim();

    if (!RegExp(r'^03\d{9}$').hasMatch(phone)) {
      return _show('Phone number 03XXXXXXXXX format mein likhein');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return _show('Sahi email address likhein');
    }
    if (password.length < 6) {
      return _show('Password kam az kam 6 characters ka ho');
    }
    if (username.length < 3 || username.length > 24) {
      return _show('Username 3 se 24 characters ka ho');
    }

    setState(() => _loading = true);

    try {
      final db = FirebaseFirestore.instance;

      final phoneDup = await db
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();
      if (phoneDup.docs.isNotEmpty) {
        throw 'Ye phone number pehle se registered hai';
      }

      final userDup = await db
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();
      if (userDup.docs.isNotEmpty) {
        throw 'Ye username le liya gaya hai';
      }

      final inviterUid = await ReferralPrefs.getInviterUid();
      final inviterName = await ReferralPrefs.getInviterName();

      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirestoreService().createUserProfile(
        uid: cred.user!.uid,
        phone: phone,
        email: email,
        username: username,
        invitedByUid: inviterUid,
        invitedByName: inviterName,
      );

      await ReferralPrefs.clear();

      if (mounted) Navigator.of(context).pop(); // pehle wali navigation ho to wohi rakhein
    } on FirebaseAuthException catch (e) {
      _show(e.message ?? 'Signup mein error aya');
    } catch (e) {
      _show(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0410),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = w * _designH / _designW;

          return Stack(
            children: [
              SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    children: [
                      // Background image
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/signup_bg.png',
                          fit: BoxFit.cover,
                        ),
                      ),

                      // Phone
                      _field(
                        w: w,
                        h: h,
                        top: 0.426,
                        height: 0.07,
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                      ),

                      // Email
                      _field(
                        w: w,
                        h: h,
                        top: 0.520,
                        height: 0.07,
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      // Password
                      _field(
                        w: w,
                        h: h,
                        top: 0.616,
                        height: 0.07,
                        controller: _passCtrl,
                        obscure: true,
                      ),

                      // Username
                      _field(
                        w: w,
                        h: h,
                        top: 0.711,
                        height: 0.07,
                        controller: _userCtrl,
                      ),

                      // SIGN UP button (clickable area)
                      Positioned(
                        left: w * 0.10,
                        width: w * 0.80,
                        top: h * 0.804,
                        height: h * 0.065,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(40),
                          onTap: _loading ? null : _signUp,
                          child: const SizedBox.expand(),
                        ),
                      ),

                      // Back button
                      Positioned(
                        left: w * 0.02,
                        top: h * 0.02,
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFFFFD700),
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_loading)
                Container(
                  color: Colors.black54,
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFFD700),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _field({
    required double w,
    required double h,
    required double top,
    required double height,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool obscure = false,
  }) {
    return Positioned(
      left: w * 0.08,
      width: w * 0.84,
      top: h * top,
      height: h * height,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
        cursorColor: const Color(0xFFFFD700),
        style: const TextStyle(color: Colors.white, fontSize: 16),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.only(left: w * 0.17),
        ),
      ),
    );
  }
}
