import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../constants.dart';
import '../data/app_database.dart';
import '../services/firebase_auth_service.dart';
import '../services/session_manager.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _key = GlobalKey<FormState>();
  final _username = TextEditingController(),
      _password = TextEditingController(),
      _name = TextEditingController(),
      _email = TextEditingController(),
      _confirm = TextEditingController();

  bool register = false, hide = true, loading = false;
  String? _pendingEmail;
  int? _pendingUserId;
  String? _pendingFirebaseUid;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final user = await SessionManager.instance.restore();
      if (!mounted) return;
      if (user != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => MainPage(user: user)),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _username.dispose();
    _password.dispose();
    _name.dispose();
    _email.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _enterApp(Map<String, Object?> user) async {
    await SessionManager.instance.save(user['id_pengguna'] as int);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => MainPage(user: user)),
    );
  }

  Future<void> _showFirebaseSetupDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Firebase Belum Terhubung'),
        content: const Text(
          'Untuk mengirim link verifikasi asli ke Gmail, hubungkan proyek ini ke Firebase terlebih dahulu:\n\n'
          '1. Jalankan `firebase login` di terminal.\n'
          '2. Jalankan `flutterfire configure` untuk Android & Web.\n'
          '3. Aktifkan Email/Password di Firebase Console > Authentication.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  String? _required(String? v, String label) {
    if (v == null || v.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  String? _usernameValidator(String? v) {
    final e = _required(v, 'Username');
    if (e != null) return e;
    if (v!.trim().length < 3) return 'Username minimal 3 karakter';
    return null;
  }

  String? _passwordValidator(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 6) return 'Password minimal 6 karakter';
    return null;
  }

  String? _emailValidator(String? v) {
    final e = _required(v, 'Email');
    if (e != null) return e;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      if (register) {
        await _registerAccount();
      } else {
        await _loginAccount();
      }
    } on FirebaseAuthFailure catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack(e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack('Terjadi kesalahan: $e');
      }
    }
  }

  Future<void> _registerAccount() async {
    final auth = FirebaseAuthService.instance;
    if (!auth.hasValidOptions) {
      setState(() => loading = false);
      await _showFirebaseSetupDialog();
      return;
    }

    final db = AppDatabase.instance;
    final dupError = await db.checkRegistrationAvailability(
      _username.text,
      _email.text,
    );
    if (!mounted) return;
    if (dupError != null) {
      setState(() => loading = false);
      _snack(dupError);
      return;
    }

    final cleanEmail = _email.text.trim().toLowerCase();
    final fbUser = await auth.registerAndSendVerification(
      name: _name.text,
      email: cleanEmail,
      password: _password.text,
    );

    final regError = await db.register(
      _name.text,
      _username.text,
      cleanEmail,
      _password.text,
      firebaseUid: fbUser.uid,
      emailVerified: false,
    );
    if (!mounted) return;
    if (regError != null) {
      setState(() => loading = false);
      _snack(regError);
      return;
    }

    final created = await db.findUserByEmail(cleanEmail);
    if (!mounted) return;
    setState(() {
      loading = false;
      _pendingEmail = cleanEmail;
      _pendingUserId = created?['id_pengguna'] as int?;
      _pendingFirebaseUid = fbUser.uid;
      _password.clear();
      _confirm.clear();
    });
    _startResendCooldown();
    _snack(
      'Link verifikasi dikirim ke $cleanEmail. Buka Gmail Anda lalu klik link verifikasinya.',
    );
  }

  Future<void> _loginAccount() async {
    final db = AppDatabase.instance;
    final auth = FirebaseAuthService.instance;
    final identity = _username.text.trim();
    final localUser = await db.findUser(identity);
    if (!mounted) return;

    // Akun admin bawaan atau akun lokal lama tanpa Firebase tetap bisa login lokal.
    final isLocalOnlyAccount = localUser != null &&
        (localUser['peran'] == 'admin' ||
            (localUser['firebase_uid'] == null &&
                (localUser['email_terverifikasi'] as int? ?? 0) == 1));

    if (isLocalOnlyAccount) {
      if (!db.verifyPassword(localUser, _password.text)) {
        setState(() => loading = false);
        _snack(
          'Password yang dimasukkan salah. Silakan periksa kolom password.',
        );
        return;
      }
      setState(() => loading = false);
      await _enterApp(localUser);
      return;
    }

    final String? email = localUser != null
        ? localUser['email'] as String
        : (identity.contains('@') ? identity.toLowerCase() : null);

    if (email == null) {
      setState(() => loading = false);
      _snack('Username atau email tidak ditemukan. Periksa kolom username.');
      return;
    }

    if (!auth.hasValidOptions) {
      setState(() => loading = false);
      await _showFirebaseSetupDialog();
      return;
    }

    final fbUser = await auth.signInAndReload(
      email: email,
      password: _password.text,
    );
    if (!mounted) return;

    if (!fbUser.emailVerified) {
      setState(() {
        loading = false;
        _pendingEmail = email;
        _pendingUserId = localUser?['id_pengguna'] as int?;
        _pendingFirebaseUid = fbUser.uid;
      });
      _snack(
        'Email belum diverifikasi. Silakan buka Gmail dan klik link verifikasi terlebih dahulu.',
      );
      return;
    }

    final verifiedUser = await db.upsertVerifiedFirebaseUser(
      name: (localUser?['nama'] as String?) ??
          fbUser.displayName ??
          email.split('@').first,
      email: email,
      password: _password.text,
      firebaseUid: fbUser.uid,
    );
    if (!mounted) return;
    setState(() => loading = false);
    await _enterApp(verifiedUser);
  }

  Future<void> _checkVerificationStatus() async {
    setState(() => loading = true);
    try {
      final verified =
          await FirebaseAuthService.instance.checkCurrentUserEmailVerified();
      if (!mounted) return;
      if (!verified) {
        setState(() => loading = false);
        _snack(
          'Email belum terverifikasi. Buka Gmail (cek juga folder Spam) dan klik link verifikasinya.',
        );
        return;
      }

      final db = AppDatabase.instance;
      Map<String, Object?>? user;
      if (_pendingUserId != null) {
        await db.markEmailVerified(
          _pendingUserId!,
          firebaseUid: _pendingFirebaseUid,
        );
        user = await db.userById(_pendingUserId!);
      } else if (_pendingEmail != null) {
        user = await db.findUserByEmail(_pendingEmail!);
        if (user != null) {
          await db.markEmailVerified(
            user['id_pengguna'] as int,
            firebaseUid: _pendingFirebaseUid,
          );
          user = await db.userById(user['id_pengguna'] as int);
        }
      }

      if (!mounted) return;
      setState(() => loading = false);
      if (user == null) {
        setState(() {
          _pendingEmail = null;
          _pendingUserId = null;
          _pendingFirebaseUid = null;
          register = false;
        });
        _snack('Email berhasil diverifikasi! Silakan login.');
        return;
      }
      _snack('Verifikasi Gmail berhasil!');
      await _enterApp(user);
    } on FirebaseAuthFailure catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack(e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack('Gagal memeriksa status verifikasi: $e');
      }
    }
  }

  Future<void> _resendVerification() async {
    if (_resendCooldown > 0 || loading) return;
    setState(() => loading = true);
    try {
      await FirebaseAuthService.instance.resendVerificationEmail();
      if (!mounted) return;
      setState(() => loading = false);
      _startResendCooldown();
      _snack('Link verifikasi baru dikirim ke $_pendingEmail.');
    } on FirebaseAuthFailure catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack(e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _snack('Gagal mengirim ulang email: $e');
      }
    }
  }

  Future<void> _cancelVerification() async {
    _cooldownTimer?.cancel();
    await FirebaseAuthService.instance.signOut();
    if (!mounted) return;
    setState(() {
      _pendingEmail = null;
      _pendingUserId = null;
      _pendingFirebaseUid = null;
      _resendCooldown = 0;
      register = false;
      _password.clear();
      _confirm.clear();
    });
  }

  InputDecoration _dec(String label, IconData icon, {String? helperText}) =>
      InputDecoration(
        labelText: label,
        helperText: helperText,
        prefixIcon: Icon(icon, color: pink),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: pink.withValues(alpha: .3)),
        ),
      );

  Widget _buildVerificationView() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CircleAvatar(
            radius: 48,
            backgroundColor: pink,
            child: Icon(
              Icons.mark_email_unread_outlined,
              color: Colors.white,
              size: 46,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Verifikasi Email Gmail',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: darkPink,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Text(
                    'Link verifikasi telah dikirim ke:',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _pendingEmail ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: darkPink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Buka aplikasi Gmail Anda (cek juga folder Spam/Promosi), klik link verifikasi langsung di email tersebut, lalu tekan tombol di bawah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: loading ? null : _checkVerificationStatus,
              style: ElevatedButton.styleFrom(
                backgroundColor: pink,
                foregroundColor: Colors.white,
              ),
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('SAYA SUDAH VERIFIKASI'),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: (loading || _resendCooldown > 0)
                ? null
                : _resendVerification,
            style: OutlinedButton.styleFrom(
              foregroundColor: darkPink,
              side: const BorderSide(color: pink),
              minimumSize: const Size.fromHeight(46),
            ),
            child: Text(
              _resendCooldown > 0
                  ? 'Kirim Ulang Email ($_resendCooldown d)'
                  : 'Kirim Ulang Email Verifikasi',
            ),
          ),
          TextButton(
            onPressed: loading ? null : _cancelVerification,
            child: const Text(
              'Kembali ke Login',
              style: TextStyle(color: darkPink),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: softPink,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _pendingEmail != null
                    ? _buildVerificationView()
                    : Form(
                        key: _key,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const CircleAvatar(
                              radius: 48,
                              backgroundColor: pink,
                              child: Icon(
                                Icons.auto_awesome,
                                color: Colors.white,
                                size: 48,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              register ? 'Buat Akun Baru' : 'Selamat Datang!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                                color: darkPink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              register
                                  ? 'Daftar akun dengan email Gmail aktif'
                                  : 'Login untuk melanjutkan belanja',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            if (register) ...[
                              TextFormField(
                                controller: _name,
                                decoration: _dec(
                                  'Nama lengkap',
                                  Icons.person_outline,
                                ),
                                validator: (v) => _required(v, 'Nama lengkap'),
                              ),
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _dec(
                                  'Email',
                                  Icons.email_outlined,
                                  helperText:
                                      'Link verifikasi akan dikirim ke Gmail Anda',
                                ),
                                validator: _emailValidator,
                              ),
                              const SizedBox(height: 13),
                            ],
                            TextFormField(
                              controller: _username,
                              autocorrect: false,
                              decoration: _dec(
                                register ? 'Username' : 'Username atau Email',
                                Icons.account_circle_outlined,
                              ),
                              validator: register
                                  ? _usernameValidator
                                  : (v) => _required(v, 'Username atau email'),
                            ),
                            const SizedBox(height: 13),
                            TextFormField(
                              controller: _password,
                              obscureText: hide,
                              decoration:
                                  _dec('Password', Icons.lock_outline).copyWith(
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => hide = !hide),
                                  icon: Icon(
                                    hide
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                ),
                              ),
                              validator: _passwordValidator,
                            ),
                            if (register) ...[
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _confirm,
                                obscureText: true,
                                decoration: _dec(
                                  'Konfirmasi password',
                                  Icons.lock_reset,
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Konfirmasi password wajib diisi';
                                  }
                                  if (v != _password.text) {
                                    return 'Konfirmasi password tidak sama';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 22),
                            SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: pink,
                                  foregroundColor: Colors.white,
                                ),
                                child: loading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(register ? 'DAFTAR' : 'LOGIN'),
                              ),
                            ),
                            TextButton(
                              onPressed: loading
                                  ? null
                                  : () {
                                      setState(() {
                                        register = !register;
                                        _key.currentState?.reset();
                                        _password.clear();
                                        _confirm.clear();
                                      });
                                    },
                              child: Text(
                                register
                                    ? 'Sudah punya akun? Login'
                                    : 'Belum punya akun? Daftar sekarang',
                                style: const TextStyle(color: darkPink),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
}
