import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';
import 'public_catalog_screen.dart';

enum _LoginRole { cashier, owner, customer }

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

  late _LoginRole _selectedRole;
  bool _obscurePassword = true;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    final initialRole = context.read<AppState>().role;
    _selectedRole =
        initialRole == UserRole.owner ? _LoginRole.owner : _LoginRole.cashier;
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

  void _handleRoleChanged(_LoginRole role) {
    if (_selectedRole == role) {
      return;
    }
    setState(() {
      _selectedRole = role;
    });

    if (role == _LoginRole.customer) {
      return;
    }

    final appRole =
        role == _LoginRole.owner ? UserRole.owner : UserRole.cashier;
    context.read<AppState>().setRole(appRole);
    _emailController.text = _demoEmailForRole(appRole);
  }

  void _handleOpenCatalog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PublicCatalogScreen()),
    );
  }

  void _handleLogin() {
    if (_selectedRole == _LoginRole.customer) {
      _handleOpenCatalog();
      return;
    }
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

  Widget _buildRoleSelector() {
    const items = [
      (
        role: _LoginRole.cashier,
        label: 'Kasir / Host',
        icon: Icons.point_of_sale_rounded,
      ),
      (
        role: _LoginRole.owner,
        label: 'Owner',
        icon: Icons.admin_panel_settings_rounded,
      ),
      (
        role: _LoginRole.customer,
        label: 'Pelanggan',
        icon: Icons.storefront_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD1FAE5)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _RoleSegmentTab(
                label: items[i].label,
                icon: items[i].icon,
                isSelected: _selectedRole == items[i].role,
                onTap: () => _handleRoleChanged(items[i].role),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrimaryCta({
    required String label,
    required VoidCallback onTap,
    IconData? leadingIcon,
  }) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF047857)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricButton() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final pulse = _pulseAnimation.value;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Color.lerp(
                const Color(0xFF064E3B).withValues(alpha: 0.35),
                const Color(0xFF10B981).withValues(alpha: 0.9),
                pulse,
              )!,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF10B981).withValues(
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
          onTap: _isAuthenticating ? null : _handleBiometricLogin,
          borderRadius: BorderRadius.circular(15),
          splashColor: const Color(0xFF10B981).withValues(alpha: 0.18),
          highlightColor: const Color(0xFF10B981).withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF064E3B).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child:
                      _isAuthenticating
                          ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFF064E3B),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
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
    );
  }

  Widget _buildStaffForm() {
    return Column(
      key: const ValueKey<String>('staff_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        _buildPrimaryCta(label: 'MASUK KE SISTEM', onTap: _handleLogin),
        const SizedBox(height: 14),
        _buildBiometricButton(),
      ],
    );
  }

  Widget _buildCustomerCatalogSection() {
    return Column(
      key: const ValueKey<String>('customer_catalog'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF0FDF4), Color(0xFFECFDF5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF064E3B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Color(0xFF064E3B),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Selamat Datang di Katalog Libas Barokah',
                      style: TextStyle(
                        color: Color(0xFF064E3B),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Cek stok Peci Rotan Gorontalo & Sarung Tenun ready secara real-time, lalu pesan langsung ke WhatsApp Owner (Bebas Biaya Admin 0%).',
                style: TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 13,
                  height: 1.48,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CatalogHighlightChip(
                    icon: Icons.bolt_rounded,
                    label: 'Stok Real-Time',
                  ),
                  _CatalogHighlightChip(
                    icon: Icons.account_balance_rounded,
                    label: 'Bank BRI',
                  ),
                  _CatalogHighlightChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Direct WA Owner',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _buildPrimaryCta(
          label: 'BUKA KATALOG PELANGGAN',
          leadingIcon: Icons.shopping_bag_outlined,
          onTap: _handleOpenCatalog,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCustomerMode = _selectedRole == _LoginRole.customer;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minScrollHeight = (constraints.maxHeight - 56).clamp(
              0.0,
              double.infinity,
            );
            final horizontalPadding = constraints.maxWidth < 380 ? 16.0 : 24.0;
            final cardPadding = constraints.maxWidth < 380 ? 18.0 : 24.0;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 28,
              ),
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
                          padding: EdgeInsets.all(cardPadding),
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
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                layoutBuilder: (currentChild, previousChildren) {
                                  return Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      ...previousChildren,
                                      if (currentChild != null) currentChild,
                                    ],
                                  );
                                },
                                child: Column(
                                  key: ValueKey<String>(
                                    isCustomerMode
                                        ? 'customer_header'
                                        : 'staff_header',
                                  ),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isCustomerMode
                                          ? 'Katalog Pelanggan'
                                          : 'Masuk ke Sistem',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF064E3B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isCustomerMode
                                          ? 'Belanja langsung tanpa login & bebas biaya admin'
                                          : 'Pilih peran akses untuk melanjutkan ke dashboard',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: const Color(0xFF64748B),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              _buildRoleSelector(),
                              const SizedBox(height: 20),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.04),
                                          end: Offset.zero,
                                        ).animate(animation),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child:
                                      isCustomerMode
                                          ? _buildCustomerCatalogSection()
                                          : _buildStaffForm(),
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

class _RoleSegmentTab extends StatelessWidget {
  const _RoleSegmentTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foregroundColor =
        isSelected ? Colors.white : const Color(0xFF064E3B);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: const Color(0xFF10B981).withValues(alpha: 0.16),
          highlightColor: const Color(0xFF10B981).withValues(alpha: 0.08),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color:
                  isSelected
                      ? const Color(0xFF064E3B)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow:
                  isSelected
                      ? [
                        BoxShadow(
                          color: const Color(0xFF064E3B).withValues(alpha: 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                      : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: foregroundColor),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogHighlightChip extends StatelessWidget {
  const _CatalogHighlightChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF047857)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF064E3B),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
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
