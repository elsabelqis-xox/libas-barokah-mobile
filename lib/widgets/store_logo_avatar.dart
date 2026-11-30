import 'package:flutter/material.dart';

class StoreLogoAvatar extends StatelessWidget {
  const StoreLogoAvatar(this.size, {super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF064E3B), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFF59E0B), blurRadius: 12, spreadRadius: 1),
        ],
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF052E2B), Color(0xFF0F766E)],
        ),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo_toko.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      color: const Color(0xFFFCD34D),
                      size: size * 0.26,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'LIBAS\nBAROKAH',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFFFCD34D),
                        fontSize: size * 0.12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
