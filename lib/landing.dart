import 'dart:ui';
import 'package:flutter/material.dart';
import 'login.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _fade;
  late final Animation<Offset> _heroSlide;
  late final Animation<Offset> _contentSlide;

  // ✨ shimmer/shine controller (pakai controller yang sama biar ringan)
  late final Animation<double> _shine;

  @override
  void initState() {
    super.initState();

    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

    _fade = Tween<double>(begin: 0, end: 1).animate(curve);

    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(curve);

    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutQuart),
    );

    _shine = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _c, curve: const Interval(0.45, 1.0)),
    );

    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF7E8FF);

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ===== Premium Background (Aurora + blur blobs) =====
          const _AuroraBackground(),

          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== Top bar: logo kecil + chip =====
                    SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.10),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _c,
                          curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
                        ),
                      ),
                      child: Row(
                        children: [
                          _MiniLogo(),
                          const SizedBox(width: 10),
                          const _PremiumChip(),
                          const Spacer(),
                          _TinyBadge(
                            text: "v1.0",
                            icon: Icons.auto_awesome_rounded,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // ===== HERO (Glass Card + Shine) =====
                    SlideTransition(
                      position: _heroSlide,
                      child: _HeroGlassCard(shine: _shine),
                    ),

                    const SizedBox(height: 22),

                    // ===== CONTENT =====
                    _AnimatedSection(
                      controller: _c,
                      intervalStart: 0.12,
                      intervalEnd: 1.0,
                      child: SlideTransition(
                        position: _contentSlide,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            const Text(
                              "Elegance in Every Detail",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF3A0D6B),
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Maison Lilac menghadirkan koleksi fashion pilihan "
                              "dengan kualitas premium dan desain eksklusif "
                              "untuk setiap momen istimewa.",
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.65,
                                color: Colors.black.withOpacity(0.62),
                              ),
                            ),

                            const SizedBox(height: 18),

                            // ===== Premium Divider (shimmer line) =====
                            _ShimmerLine(controller: _c),

                            const SizedBox(height: 18),

                            // ===== FEATURES (stagger) =====
                            _Stagger(
                              controller: _c,
                              baseDelay: 0.18,
                              child: const _FeatureItem(
                                icon: Icons.verified_rounded,
                                title: "Produk Premium",
                                desc: "Koleksi eksklusif dengan kurasi kualitas terbaik.",
                              ),
                            ),
                            _Stagger(
                              controller: _c,
                              baseDelay: 0.30,
                              child: const _FeatureItem(
                                icon: Icons.inventory_2_outlined,
                                title: "Manajemen Modern",
                                desc: "Dashboard admin rapi & terintegrasi Supabase.",
                              ),
                            ),
                            _Stagger(
                              controller: _c,
                              baseDelay: 0.42,
                              child: const _FeatureItem(
                                icon: Icons.trending_up_rounded,
                                title: "Siap Skala Bisnis",
                                desc: "UI/UX dirancang untuk workflow profesional.",
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ===== CTA (Premium Button + Shine) =====
                            _CTAButtonPremium(
                              controller: _c,
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const LoginScreen()),
                                );
                              },
                            ),

                            const SizedBox(height: 14),

                            Center(
                              child: Text(
                                "© ${DateTime.now().year} Maison Lilac",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black.withOpacity(0.45),
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================
// Aurora Background (premium feel)
// =====================
class _AuroraBackground extends StatelessWidget {
  const _AuroraBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // base gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFF7E8FF),
                Color(0xFFF1D7FF),
                Color(0xFFEDE6FF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),

        // blurred blobs
        Positioned(
          top: -80,
          left: -60,
          child: _BlurBlob(
            size: 220,
            color: const Color(0xFFCE93D8),
            opacity: 0.35,
          ),
        ),
        Positioned(
          top: 120,
          right: -80,
          child: _BlurBlob(
            size: 260,
            color: const Color(0xFF8E24AA),
            opacity: 0.22,
          ),
        ),
        Positioned(
          bottom: -90,
          left: 30,
          child: _BlurBlob(
            size: 260,
            color: const Color(0xFFB388FF),
            opacity: 0.22,
          ),
        ),

        // subtle grain overlay (cheap trick that looks expensive)
        Positioned.fill(
          child: Opacity(
            opacity: 0.07,
            child: CustomPaint(
              painter: _GrainPainter(),
            ),
          ),
        ),
      ],
    );
  }
}

class _BlurBlob extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _BlurBlob({
    required this.size,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withOpacity(opacity),
        ),
      ),
    );
  }
}

// Simple grain noise using dots
class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.08);
    // light pseudo grain: deterministic pattern
    const step = 7.0;
    for (double y = 0; y < size.height; y += step) {
      for (double x = 0; x < size.width; x += step) {
        if (((x + y).toInt() % 3) == 0) {
          canvas.drawCircle(Offset(x, y), 0.6, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =====================
// Top mini logo & chip
// =====================
class _MiniLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFF8E24AA), Color(0xFFCE93D8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.20),
            blurRadius: 14,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
    );
  }
}

class _PremiumChip extends StatelessWidget {
  const _PremiumChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withOpacity(0.55),
        border: Border.all(color: Colors.white.withOpacity(0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.workspace_premium_rounded, size: 16, color: Color(0xFF6A1B9A)),
          SizedBox(width: 6),
          Text(
            "Premium Admin",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: Color(0xFF4A148C),
            ),
          )
        ],
      ),
    );
  }
}

class _TinyBadge extends StatelessWidget {
  final String text;
  final IconData icon;

  const _TinyBadge({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withOpacity(0.55),
        border: Border.all(color: Colors.white.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6A1B9A)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4A148C),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================
// HERO glass card
// =====================
class _HeroGlassCard extends StatelessWidget {
  final Animation<double> shine;

  const _HeroGlassCard({required this.shine});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          // background gradient
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(26),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF7B1FA2),
                  Color(0xFFCE93D8),
                  Color(0xFFE1BEE7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // glass blur overlay
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                ),
              ),
            ),
          ),

          // shine sweep
          Positioned.fill(
            child: AnimatedBuilder(
              animation: shine,
              builder: (_, __) {
                return Transform.translate(
                  offset: Offset(shine.value * 220, 0),
                  child: Transform.rotate(
                    angle: -0.35,
                    child: Container(
                      width: 120,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.00),
                            Colors.white.withOpacity(0.25),
                            Colors.white.withOpacity(0.00),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // content
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white.withOpacity(0.18),
                        border: Border.all(color: Colors.white.withOpacity(0.25)),
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          size: 30, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Maison Lilac",
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "Fashion • Collection • Elegance",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.88),
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "Admin panel yang cepat, rapi, dan siap dipakai untuk operasional harian.",
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================
// Section with Interval
// =====================
class _AnimatedSection extends StatelessWidget {
  final AnimationController controller;
  final double intervalStart;
  final double intervalEnd;
  final Widget child;

  const _AnimatedSection({
    required this.controller,
    required this.intervalStart,
    required this.intervalEnd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final anim = CurvedAnimation(
      parent: controller,
      curve: Interval(intervalStart, intervalEnd, curve: Curves.easeOut),
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(anim),
      child: child,
    );
  }
}

// =====================
// Shimmer divider line
// =====================
class _ShimmerLine extends StatelessWidget {
  final AnimationController controller;
  const _ShimmerLine({required this.controller});

  @override
  Widget build(BuildContext context) {
    final anim = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: controller, curve: const Interval(0.20, 1.0)),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.6),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withOpacity(0.8)),
        ),
        child: AnimatedBuilder(
          animation: anim,
          builder: (_, __) {
            return Transform.translate(
              offset: Offset(anim.value * 120, 0),
              child: Container(
                width: 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFF8E24AA).withOpacity(0.25),
                      Colors.transparent,
                    ],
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

// =====================
// Stagger item animation
// =====================
class _Stagger extends StatelessWidget {
  final AnimationController controller;
  final double baseDelay;
  final Widget child;

  const _Stagger({
    required this.controller,
    required this.baseDelay,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(
      parent: controller,
      curve: Interval(baseDelay, 1.0, curve: Curves.easeOut),
    );

    final slide = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Interval(baseDelay, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(fade),
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }
}

// =====================
// CTA Button Premium (shine + press micro)
// =====================
class _CTAButtonPremium extends StatefulWidget {
  final AnimationController controller;
  final VoidCallback onTap;

  const _CTAButtonPremium({required this.controller, required this.onTap});

  @override
  State<_CTAButtonPremium> createState() => _CTAButtonPremiumState();
}

class _CTAButtonPremiumState extends State<_CTAButtonPremium> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF6A1B9A);

    final anim = CurvedAnimation(
      parent: widget.controller,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOutBack),
    );

    final scaleIn = Tween<double>(begin: 0.96, end: 1.0).animate(anim);
    final opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: widget.controller, curve: const Interval(0.50, 1.0)),
    );

    final shine = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: widget.controller, curve: const Interval(0.62, 1.0)),
    );

    return FadeTransition(
      opacity: opacity,
      child: ScaleTransition(
        scale: scaleIn,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 120),
            scale: _pressed ? 0.98 : 1.0,
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 7,
                      ),
                      onPressed: widget.onTap,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.lock_open_rounded, color: Colors.white),
                          SizedBox(width: 10),
                          Text(
                            "MASUK ADMIN",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // shine overlay
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: shine,
                          builder: (_, __) {
                            return Transform.translate(
                              offset: Offset(shine.value * 200, 0),
                              child: Transform.rotate(
                                angle: -0.35,
                                child: Container(
                                  width: 120,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withOpacity(0.0),
                                        Colors.white.withOpacity(0.25),
                                        Colors.white.withOpacity(0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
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
}

// =====================
// Feature Item (lebih premium + line icon background)
// =====================
class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.70),
        border: Border.all(color: Colors.white.withOpacity(0.80)),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF8E24AA), Color(0xFFCE93D8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withOpacity(0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 10),
                )
              ],
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3A0D6B),
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black.withOpacity(0.62),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
