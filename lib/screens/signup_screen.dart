import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_helpers.dart';
import '../services/referral_prefs.dart';
import '../services/firestore_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Original image size (width x height)
  static const double _imgW = 901;
  static const double _imgH = 1600;

  static const Color _gold = Color(0xFFF5C451);

  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();

  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _signUp() async {
    if (_loading) return;

    final rawPhone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final username = _usernameCtrl.text.trim();

    if (!isValidPkPhone(rawPhone)) {
      _showMsg('Sahi phone number daalein (+92 ke saath 10 digits)');
      return;
    }
    if (!isValidEmail(email)) {
      _showMsg('Sahi email address daalein');
      return;
    }
    if (password.length < 6) {
      _showMsg('Password kam se kam 6 characters ka ho');
      return;
    }
    if (username.length < 3 || username.length > 24) {
      _showMsg('Username 3 se 24 characters ka ho');
      return;
    }

    final phone = normalizePkPhone(rawPhone);
    final db = FirebaseFirestore.instance;

    setState(() => _loading = true);

    String? pendingInviter;
    try {
      final phoneDup = await db
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();
      if (phoneDup.docs.isNotEmpty) {
        _showMsg('Yeh phone number pehle se registered hai');
        return;
      }

      final userDup = await db
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();
      if (userDup.docs.isNotEmpty) {
        _showMsg('Yeh username pehle se le liya gaya hai');
        return;
      }

      pendingInviter = await ReferralPrefs.consumePending();
      String? inviterName;
      if (pendingInviter != null) {
        final inviterDoc =
            await db.collection('users').doc(pendingInviter).get();
        inviterName = inviterDoc.data()?['username'] as String?;
      }

      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      final uid = cred.user!.uid;

      await FirestoreService().createUserProfile(
        uid: uid,
        phone: phone,
        email: email,
        username: username,
        invitedByUid: pendingInviter,
        invitedByName: inviterName,
      );

      if (!mounted) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (e) {
      if (pendingInviter != null) {
        await ReferralPrefs.savePending(pendingInviter);
      }
      _showMsg(authErrorMessage(e));
    } catch (e) {
      if (pendingInviter != null) {
        await ReferralPrefs.savePending(pendingInviter);
      }
      _showMsg('Account nahi bana, dobara koshish karein: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                // Width ke hisaab se scale: image screen ki chaurai bhar de
                final boxW = constraints.maxWidth;
                final boxH = boxW * (_imgH / _imgW);
                final screenH = constraints.maxHeight;
                final contentH = boxH > screenH ? boxH : screenH;

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: SizedBox(
                    width: boxW,
                    height: contentH,
                    child: Stack(
                      children: [
                        // Background image
                        Positioned(
                          left: 0,
                          top: 0,
                          width: boxW,
                          height: boxH,
                          child: Image.asset(
                            'assets/images/sitara_live_signup.jpeg',
                            fit: BoxFit.fill,
                          ),
                        ),

                        // Phone
                        _field(
                          boxW: boxW,
                          boxH: boxH,
                          top: 0.425,
                          controller: _phoneCtrl,
                          keyboard: TextInputType.phone,
                        ),

                        // Email
                        _field(
                          boxW: boxW,
                          boxH: boxH,
                          top: 0.520,
                          controller: _emailCtrl,
                          keyboard: TextInputType.emailAddress,
                        ),

                        // Password
                        _field(
                          boxW: boxW,
                          boxH: boxH,
                          top: 0.616,
                          controller: _passwordCtrl,
                          obscure: _obscure,
                          suffix: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: _gold,
                              size: boxH * 0.028,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),

                        // Username
                        _field(
                          boxW: boxW,
                          boxH: boxH,
                          top: 0.710,
                          controller: _usernameCtrl,
                        ),

                        // SIGN UP button (image ke upar clickable area)
                        Positioned(
                          left: boxW * 0.105,
                          top: boxH * 0.804,
                          width: boxW * 0.79,
                          height: boxH * 0.066,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(boxH * 0.033),
                              splashColor: _gold.withValues(alpha: 0.25),
                              onTap: _loading ? null : _signUp,
                              child: Center(
                                child: _loading
                                    ? SizedBox(
                                        width: boxH * 0.03,
                                        height: boxH * 0.03,
                                        child:
                                            const CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: _gold,
                                        ),
                                      )
                                    : const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Back button (screen ke upar, scroll se alag)
            Positioned(
              left: 4,
              top: 4,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: _gold),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required double boxW,
    required double boxH,
    required double top,
    required TextEditingController controller,
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Positioned(
      left: boxW * 0.08,
      top: boxH * top,
      width: boxW * 0.84,
      height: boxH * 0.075,
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: boxH * 0.021,
        ),
        cursorColor: _gold,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          // Labels image mein already printed hain, is liye hint nahi
          hintText: null,
          contentPadding: EdgeInsets.only(
            left: boxW * 0.17,
            right: boxW * 0.05,
          ),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}