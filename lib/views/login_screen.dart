import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';
import 'public_catalog_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController(
    text: 'password123',
  );
  final LocalAuthentication _localAuth = LocalAuthentication();

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool _obscurePassword = true;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    final initialRole = context.read<AppState>().role;
    _emailController.text = _demoEmailForRole(initialRole);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _demoEmailForRole(UserRole role) {
    return role == UserRole.owner
        ? 'owner@libasbarokah.id'
        : 'kasir@libasbarokah.id';
  }

  void _handleRoleChanged(UserRole role) {
    context.read<AppState>().setRole(role);
    _emailController.text = _demoEmailForRole(role);
  }

  void _handleLogin() {
    final selectedRole = context.read<AppState>().role;
    if (selectedRole == UserRole.owner) {
      Navigator.of(context).pushReplacementNamed('/owner-dashboard');
      return;
    }
    Navigator.of(context).pushReplacementNamed('/dashboard');
  }

  bool get _shouldSimulateBiometric {
    return kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS);
  }

  Future<void> _handleBiometricLogin() async {
    if (_isAuthenticating) {
      return;
    }

    setState(() {
      _isAuthenticating = true;
    });

    var authenticated = false;
    try {
      if (_shouldSimulateBiometric) {
        authenticated = await _showBiometricSimulationDialog();
      } else {
        authenticated = await _authenticateNativeBiometric();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }

    if (!mounted || !authenticated) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Autentikasi Biometrik Berhasil! Selamat bertugas.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

    _handleLogin();
  }

  Future<bool> _authenticateNativeBiometric() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      if (!isSupported && !canCheckBiometrics) {
        _showErrorSnackBar(
          'Perangkat belum mendukung atau belum mengaktifkan biometrik.',
        );
        return false;
      }

      return await _localAuth.authenticate(
        localizedReason:
            'Pindai sidik jari untuk masuk cepat ke kasir Libas Barokah',
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException catch (error) {
      _showErrorSnackBar(
        error.message ?? 'Autentikasi biometrik dibatalkan atau gagal.',
      );
      return false;
    } catch (_) {
      _showErrorSnackBar('Gagal menjalankan pemindai biometrik perangkat.');
      return false;
    }
  }

  Future<bool> _showBiometricSimulationDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const _BiometricSimulationDialog(),
    );
    return result ?? false;
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    required IconData prefixIcon,
    String? hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF064E3B)),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF4FBF7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF047857), width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userRole = context.watch<AppState>().role;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minScrollHeight = (constraints.maxHeight - 56).clamp(
              0.0,
              double.infinity,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minScrollHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 26,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF064E3B,
                                ).withValues(alpha: 0.22),
                                blurRadius: 24,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFFCD34D),
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFF59E0B,
                                      ).withValues(alpha: 0.45),
                                      blurRadius: 16,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.png.jpeg',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'TOKO LIBAS BAROKAH',
                                textAlign: TextAlign.center,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Pusat Grosir & Ecer Sarung Lamiri, BHS, Ketjubung & Peci Rotan Gorontalo',
                                textAlign: TextAlign.center,
                                style: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 13.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(
                                        0xFFF59E0B,
                                      ).withValues(alpha: 0.22),
                                      const Color(
                                        0xFF10B981,
                                      ).withValues(alpha: 0.24),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(
                                      0xFFFCD34D,
                                    ).withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  'Kualitas Premium • Harga Termurah',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFFFEF3C7),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '@libasbarokah',
                                textAlign: TextAlign.center,
                                style: Theme.of(
                                  context,
                                ).textTheme.labelLarge?.copyWith(
                                  color: const Color(0xFFF59E0B),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFD1FAE5)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF064E3B,
                                ).withValues(alpha: 0.08),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                              BoxShadow(
                                color: const Color(
                                  0xFF064E3B,
                                ).withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Masuk ke Sistem',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF064E3B),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pilih peran akses untuk melanjutkan ke dashboard',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: const Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 18),
                              SegmentedButton<UserRole>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment<UserRole>(
                                    value: UserRole.cashier,
                                    icon: Icon(
                                      Icons.point_of_sale_rounded,
                                      size: 18,
                                    ),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Kasir / Host',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  ButtonSegment<UserRole>(
                                    value: UserRole.owner,
                                    icon: Icon(
                                      Icons.verified_user_outlined,
                                      size: 18,
                                    ),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Owner',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                selected: {userRole},
                                onSelectionChanged: (selection) {
                                  _handleRoleChanged(selection.first);
                                },
                                style: ButtonStyle(
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, 48),
                                  ),
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  side: const WidgetStatePropertyAll(
                                    BorderSide(color: Color(0xFFD1FAE5)),
                                  ),
                                  shape: WidgetStatePropertyAll(
                                    RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  backgroundColor:
                                      WidgetStateProperty.resolveWith((states) {
                                        if (states.contains(
                                          WidgetState.selected,
                                        )) {
                                          return const Color(0xFF064E3B);
                                        }
                                        return const Color(0xFFF8FAFC);
                                      }),
                                  foregroundColor:
                                      WidgetStateProperty.resolveWith((states) {
                                        if (states.contains(
                                          WidgetState.selected,
                                        )) {
                                          return Colors.white;
                                        }
                                        return const Color(0xFF064E3B);
                                      }),
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _buildInputDecoration(
                                  labelText: 'Email',
                                  hintText: 'nama@libasbarokah.id',
                                  prefixIcon: Icons.email_outlined,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                decoration: _buildInputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icons.lock_outline,
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF064E3B),
                                      Color(0xFF047857),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF064E3B,
                                      ).withValues(alpha: 0.28),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _handleLogin,
                                    borderRadius: BorderRadius.circular(16),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'MASUK KE SISTEM',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              AnimatedBuilder(
                                animation: _pulseAnimation,
                                builder: (context, child) {
                                  final pulse = _pulseAnimation.value;
                                  return Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Color.lerp(
                                          const Color(
                                            0xFF064E3B,
                                          ).withValues(alpha: 0.35),
                                          const Color(
                                            0xFF10B981,
                                          ).withValues(alpha: 0.9),
                                          pulse,
                                        )!,
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF10B981)
                                              .withValues(
                                                alpha: 0.08 + (pulse * 0.14),
                                              ),
                                          blurRadius: 10 + (pulse * 6),
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: child,
                                  );
                                },
                                child: Material(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(15),
                                  child: InkWell(
                                    onTap:
                                        _isAuthenticating
                                            ? null
                                            : _handleBiometricLogin,
                                    borderRadius: BorderRadius.circular(15),
                                    splashColor: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.18),
                                    highlightColor: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.08),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF064E3B,
                                              ).withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child:
                                                _isAuthenticating
                                                    ? const Padding(
                                                      padding: EdgeInsets.all(
                                                        10,
                                                      ),
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2.2,
                                                            color: Color(
                                                              0xFF064E3B,
                                                            ),
                                                          ),
                                                    )
                                                    : const Icon(
                                                      Icons.fingerprint_rounded,
                                                      color: Color(0xFF064E3B),
                                                      size: 24,
                                                    ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Akses Cepat Biometrik',
                                                  style: TextStyle(
                                                    color: Color(0xFF064E3B),
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Ketuk untuk Login Cepat Sidik Jari',
                                                  style: TextStyle(
                                                    color: Color(0xFF047857),
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: Color(0xFF064E3B),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: const [
                                  Expanded(
                                    child: Divider(color: Color(0xFFE2E8F0)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'Mode Tamu Pelanggan',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(color: Color(0xFFE2E8F0)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder:
                                          (_) => const PublicCatalogScreen(),
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0F766E),
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  side: const BorderSide(
                                    color: Color(0xFF0F766E),
                                    width: 1.4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.storefront_outlined,
                                      color: Color(0xFF0F766E),
                                      size: 24,
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Lihat Katalog Pelanggan (Tanpa Login)',
                                            style: TextStyle(
                                              color: Color(0xFF064E3B),
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Cek stok peci & sarung ready atau pesan langsung via WhatsApp',
                                            style: TextStyle(
                                              color: Color(0xFF475569),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 6),
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 15,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: Text(
                            'Sistem Informasi Omnichannel POS • v1.0.0',
                            textAlign: TextAlign.center,
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BiometricSimulationDialog extends StatefulWidget {
  const _BiometricSimulationDialog();

  @override
  State<_BiometricSimulationDialog> createState() =>
      _BiometricSimulationDialogState();
}

class _BiometricSimulationDialogState extends State<_BiometricSimulationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;
  bool _isVerified = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _runVerificationSequence();
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _runVerificationSequence() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) {
      return;
    }

    setState(() {
      _isVerified = true;
    });
    _glowController.stop();

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Simulasi Pemindai Sidik Jari',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF064E3B),
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isVerified
                    ? 'Identitas terverifikasi, membuka dashboard...'
                    : 'Memindai sensor biometrik perangkat...',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                child:
                    _isVerified
                        ? Container(
                          key: const ValueKey<String>('verified'),
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFECFDF5),
                            border: Border.all(
                              color: const Color(0xFF10B981),
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF10B981,
                                ).withValues(alpha: 0.35),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF059669),
                            size: 52,
                          ),
                        )
                        : AnimatedBuilder(
                          key: const ValueKey<String>('scanning'),
                          animation: _glowController,
                          builder: (context, child) {
                            final t = _glowController.value;
                            return Transform.scale(
                              scale: 0.96 + (t * 0.08),
                              child: Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFECFDF5),
                                      Color(0xFFD1FAE5),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  border: Border.all(
                                    color: Color.lerp(
                                      const Color(0xFF047857),
                                      const Color(0xFF34D399),
                                      t,
                                    )!,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withValues(alpha: 0.25 + (t * 0.35)),
                                      blurRadius: 16 + (t * 14),
                                      spreadRadius: 1 + (t * 3),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.fingerprint_rounded,
                                  color: Color(0xFF064E3B),
                                  size: 52,
                                ),
                              ),
                            );
                          },
                        ),
              ),
              const SizedBox(height: 22),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child:
                    _isVerified
                        ? const LinearProgressIndicator(
                          value: 1,
                          minHeight: 6,
                          backgroundColor: Color(0xFFD1FAE5),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF059669),
                          ),
                        )
                        : const LinearProgressIndicator(
                          minHeight: 6,
                          backgroundColor: Color(0xFFD1FAE5),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF047857),
                          ),
                        ),
              ),
              const SizedBox(height: 16),
              if (!_isVerified)
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(
                    'Batalkan',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
