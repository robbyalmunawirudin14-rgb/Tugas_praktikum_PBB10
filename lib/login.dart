import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  // mengambil instance FirebaseAuth
  final _auth = FirebaseAuth.instance;

  bool _modeDaftar = false; // false = Login, true = Register
  bool _loading = false;
  bool _sembunyiPassword = true;
  String? _pesanError; // pesan kesalahan dari Firebase

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  // ===================== VALIDASI INPUT =====================
  String? _validasiEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email tidak boleh kosong';
    if (email.contains(' ')) return 'Email tidak boleh mengandung spasi';
    final regex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
    if (!regex.hasMatch(email)) {
      return 'Format email tidak valid (contoh: nama@gmail.com)';
    }
    return null;
  }

  String? _validasiPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password tidak boleh kosong';
    if (password.length < 6) return 'Password minimal 6 karakter';
    // aturan tambahan hanya saat Register
    if (_modeDaftar) {
      final adaHuruf = RegExp(r'[A-Za-z]').hasMatch(password);
      final adaAngka = RegExp(r'\d').hasMatch(password);
      if (!adaHuruf || !adaAngka) {
        return 'Password harus mengandung huruf dan angka';
      }
    }
    return null;
  }

  String? _validasiKonfirmasi(String? value) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password tidak boleh kosong';
    }
    if (value != _passwordController.text) {
      return 'Konfirmasi password tidak sama dengan password';
    }
    return null;
  }

  // ===================== TERJEMAH ERROR FIREBASE =====================
  String _pesanDariKode(String kode) {
    switch (kode) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
        return 'Akun dengan email ini belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return 'Terjadi kesalahan ($kode).';
    }
  }

  // ===================== LOGIN / REGISTER =====================
  Future<void> _submit() async {
    setState(() => _pesanError = null);

    // jalankan semua validator; kalau ada yang salah, berhenti di sini
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_modeDaftar) {
        await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
      // jika berhasil, AuthWrapper otomatis pindah ke HomePage
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final pesan = _pesanDariKode(e.code);
      setState(() => _pesanError = pesan);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(pesan)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _pesanError = 'Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _gantiMode() {
    setState(() {
      _modeDaftar = !_modeDaftar;
      _pesanError = null;
      _konfirmasiController.clear();
    });
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_modeDaftar ? 'Register' : 'Login'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    _modeDaftar ? Icons.person_add_alt_1 : Icons.lock_outline,
                    size: 64,
                    color: warna.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _modeDaftar ? 'Buat Akun Baru' : 'Selamat Datang',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 24),

                  // Kotak pesan error dari Firebase
                  if (_pesanError != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: warna.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: warna.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pesanError!,
                              style: TextStyle(color: warna.onErrorContainer),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: _validasiEmail,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _sembunyiPassword,
                    textInputAction: _modeDaftar
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!_modeDaftar) _submit();
                    },
                    validator: _validasiPassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _sembunyiPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () => setState(
                          () => _sembunyiPassword = !_sembunyiPassword,
                        ),
                      ),
                    ),
                  ),

                  // Konfirmasi password (hanya saat Register)
                  if (_modeDaftar) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _konfirmasiController,
                      obscureText: _sembunyiPassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: _validasiKonfirmasi,
                      decoration: const InputDecoration(
                        labelText: 'Konfirmasi Password',
                        prefixIcon: Icon(Icons.lock_reset),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Tombol utama
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_modeDaftar ? 'Register' : 'Login'),
                  ),
                  const SizedBox(height: 8),

                  // Ganti mode Login <-> Register
                  TextButton(
                    onPressed: _loading ? null : _gantiMode,
                    child: Text(
                      _modeDaftar
                          ? 'Sudah punya akun? Login'
                          : 'Belum punya akun? Register',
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
}