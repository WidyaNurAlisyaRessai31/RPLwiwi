import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

class FirebaseAuthFailure implements Exception {
  final String message;
  const FirebaseAuthFailure(this.message);

  @override
  String toString() => message;
}

class FirebaseAuthService {
  FirebaseAuthService._();
  static final FirebaseAuthService instance = FirebaseAuthService._();

  static const Map<String, String> _errorMessages = {
    'email-already-in-use':
        'Email sudah terdaftar. Tidak dapat mendaftar lagi dengan email yang sama.',
    'invalid-email': 'Format email tidak valid.',
    'weak-password': 'Password terlalu lemah (minimal 6 karakter).',
    'user-not-found': 'Email tidak ditemukan atau belum terdaftar.',
    'wrong-password': 'Password yang dimasukkan salah.',
    'invalid-credential': 'Email atau password salah.',
    'user-disabled': 'Akun ini telah dinonaktifkan.',
    'too-many-requests':
        'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.',
    'network-request-failed':
        'Koneksi internet bermasalah. Pastikan terhubung ke internet.',
    'operation-not-allowed':
        'Login Email/Password belum diaktifkan di Firebase Console.',
  };

  bool _initialized = false;

  /// Mengembalikan true jika `firebase_options.dart` sudah diisi konfigurasi asli.
  bool get hasValidOptions {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      return opts.apiKey.isNotEmpty &&
          !opts.apiKey.startsWith('GANTI_') &&
          opts.projectId.isNotEmpty &&
          !opts.projectId.startsWith('GANTI_');
    } on UnsupportedError {
      return false;
    }
  }

  bool get isReady => _initialized && Firebase.apps.isNotEmpty;

  /// Menginisialisasi Firebase jika konfigurasi platform sudah tersedia.
  Future<void> ensureInitialized() async {
    if (_initialized || !hasValidOptions) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  FirebaseAuth get _auth {
    if (!isReady) {
      throw const FirebaseAuthFailure(
        'Firebase belum terhubung. Jalankan `firebase login` dan `flutterfire configure`.',
      );
    }
    return FirebaseAuth.instance;
  }

  String _mapError(FirebaseAuthException e) =>
      _errorMessages[e.code] ?? 'Autentikasi gagal (${e.code}).';

  /// Mendaftarkan akun ke Firebase Auth dan mengirim link verifikasi ke Gmail.
  Future<User> registerAndSendVerification({
    required String name,
    required String email,
    required String password,
  }) async {
    await ensureInitialized();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const FirebaseAuthFailure('Gagal membuat akun Firebase.');
      }
      await user.updateDisplayName(name.trim());
      await user.sendEmailVerification();
      return user;
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthFailure(_mapError(e));
    }
  }

  /// Login ke Firebase Auth lalu memuat ulang status `emailVerified`.
  Future<User> signInAndReload({
    required String email,
    required String password,
  }) async {
    await ensureInitialized();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const FirebaseAuthFailure('Gagal memuat akun Firebase.');
      }
      await user.reload();
      return _auth.currentUser ?? user;
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthFailure(_mapError(e));
    }
  }

  /// Mengecek apakah email pengguna aktif sudah diverifikasi di Gmail.
  Future<bool> checkCurrentUserEmailVerified() async {
    await ensureInitialized();
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Mengirim ulang email verifikasi ke Gmail pengguna aktif.
  Future<void> resendVerificationEmail() async {
    await ensureInitialized();
    final user = _auth.currentUser;
    if (user == null) {
      throw const FirebaseAuthFailure(
        'Sesi verifikasi berakhir. Silakan login kembali untuk mengirim ulang.',
      );
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthFailure(_mapError(e));
    }
  }

  Future<void> signOut() async {
    if (!isReady) return;
    await _auth.signOut();
  }
}
