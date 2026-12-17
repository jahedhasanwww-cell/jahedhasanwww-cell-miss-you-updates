import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../state/miss_you_controller.dart';
import 'main_shell.dart';

class AuthScreen extends StatefulWidget {
  final MissYouController controller;
  const AuthScreen({super.key, required this.controller});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _onEmailSubmit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'সঠিক ইমেইল ঠিকানা লিখুন');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে');
      return;
    }
    if (_isRegister && name.isEmpty) {
      setState(() => _error = 'আপনার নাম লিখুন');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
        await cred.user?.updateDisplayName(name);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      }
      await _finishSignIn();
    } on FirebaseAuthException catch (e) {
      setState(() {
        _loading = false;
        _error = e.message ?? 'লগইন সম্পন্ন করা যায়নি';
      });
    } catch (_) {
      setState(() {
        _loading = false;
        _error = 'ইমেইল বা পাসওয়ার্ড যাচাই করুন';
      });
    }
  }

  Future<void> _onGoogleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final googleUser = await GoogleSignIn(
        serverClientId:
            '914825623456-fbc35cisr2jbbouurlkkh8ilck70vhde.apps.googleusercontent.com',
      ).signIn();
      if (googleUser == null) {
        setState(() => _loading = false);
        return;
      }
      final gAuth = await googleUser.authentication;
      final cred = GoogleAuthProvider.credential(accessToken: gAuth.accessToken, idToken: gAuth.idToken);
      await FirebaseAuth.instance.signInWithCredential(cred);
      await _finishSignIn();
    } catch (_) {
      setState(() {
        _loading = false;
        _error = 'Google লগইন সম্পন্ন হয়নি। ইমেইল ও পাসওয়ার্ড দিয়ে লগইন করুন।';
      });
    }
  }

  Future<void> _finishSignIn() async {
    await widget.controller.attachAuthenticatedSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MainShell(controller: widget.controller)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.controller.palette;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.bgTop, p.bgMid, p.bgBottom]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset('assets/images/logo_7.png', width: 92, height: 92),
                  ),
                  const SizedBox(height: 14),
                  Text('Miss You', style: TextStyle(fontFamily: 'LatoDisplay', fontSize: 28, fontWeight: FontWeight.w700, color: p.textPrimary)),
                  const SizedBox(height: 4),
                  Text('দুজনের প্রাইভেট ও সুরক্ষিত ভালোবাসার স্পেস', style: TextStyle(fontSize: 13, color: p.textSecondary)),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              _modeTab('লগইন', !_isRegister, p, () => setState(() { _isRegister = false; _error = null; })),
                              _modeTab('নতুন একাউন্ট', _isRegister, p, () => setState(() { _isRegister = true; _error = null; })),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_isRegister) ...[
                          _input(_nameCtrl, 'আপনার নাম', Icons.person_outline_rounded, p),
                          const SizedBox(height: 12),
                        ],
                        _input(_emailCtrl, 'ইমেইল ঠিকানা', Icons.email_outlined, p, keyboard: TextInputType.emailAddress),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          style: TextStyle(color: p.textPrimary, fontSize: 14.5),
                          decoration: InputDecoration(
                            hintText: 'পাসওয়ার্ড',
                            hintStyle: TextStyle(color: p.textMuted),
                            prefixIcon: Icon(Icons.lock_outline_rounded, color: p.textMuted, size: 20),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: p.textMuted, size: 20),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                            filled: true,
                            fillColor: p.pillBg,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.primary, width: 1.4)),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(_error!, style: TextStyle(color: p.danger, fontSize: 12.5)),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _onEmailSubmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: _loading
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_isRegister ? 'রেজিস্টার করুন' : 'লগইন করুন', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(child: Divider(color: p.border)),
                            Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('অথবা', style: TextStyle(fontSize: 12, color: p.textMuted))),
                            Expanded(child: Divider(color: p.border)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: _loading ? null : _onGoogleSignIn,
                            icon: Icon(Icons.g_mobiledata_rounded, size: 28, color: p.textPrimary),
                            label: Text('Google দিয়ে লগইন করুন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                            style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTab(String label, bool active, dynamic p, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: active ? p.primary : Colors.transparent, borderRadius: BorderRadius.circular(10)),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(color: active ? Colors.white : p.textSecondary, fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
      ),
    );
  }

  Widget _input(TextEditingController c, String hint, IconData icon, dynamic p, {TextInputType? keyboard}) {
    return TextField(
      controller: c,
      keyboardType: keyboard,
      style: TextStyle(color: p.textPrimary, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.textMuted),
        prefixIcon: Icon(icon, color: p.textMuted, size: 20),
        filled: true,
        fillColor: p.pillBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.primary, width: 1.4)),
      ),
    );
  }
}
