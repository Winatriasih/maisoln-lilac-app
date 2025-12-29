import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login.dart';
import 'about.dart';
import 'contact.dart';
import 'product_list.dart';
import 'add_product.dart';
import 'category_list.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool _loading = true;

  int _totalProduk = 0;
  int _stokHabis = 0;
  int _totalKategori = 0;

  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  Future<void> _loadSummary() async {
    setState(() => _loading = true);
    try {
      final productRows = await supabase.from('products').select('id, stock');
      final categoryRows = await supabase.from('categories').select('id');

      int totalProduk = 0;
      int stokHabis = 0;

      for (final row in (productRows as List)) {
        totalProduk++;
        final stock = _toInt(row['stock']);
        if (stock == 0) stokHabis++;
      }

      if (!mounted) return;
      setState(() {
        _totalProduk = totalProduk;
        _stokHabis = stokHabis;
        _totalKategori = (categoryRows as List).length;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil data dashboard: $e')),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await supabase.auth.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return "Selamat pagi";
    if (h < 15) return "Selamat siang";
    if (h < 18) return "Selamat sore";
    return "Selamat malam";
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF7E8FF);
    const dark = Color(0xFF2E0B4F);
    const accent = Color(0xFF6A1B9A);

    return Scaffold(
      backgroundColor: bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Admin Dashboard",
          style: TextStyle(
            color: dark,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 0.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh_rounded, color: accent),
            onPressed: _loadSummary,
          ),
          IconButton(
            tooltip: "Logout",
            icon: const Icon(Icons.logout_rounded, color: accent),
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          // ===== Background premium (gradient blobs) =====
          const _PremiumBackground(),

          RefreshIndicator(
            onRefresh: _loadSummary,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 96, 18, 18),
              children: [
                // ===== Hero Header =====
                _HeroHeader(
                  title: "Maison Lilac • Admin Panel",
                  subtitle:
                      "Kelola produk, kategori, dan informasi toko dengan tampilan premium.",
                  greeting: _greeting(),
                  loading: _loading,
                  onPrimary: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddProductPage()),
                    ).then((_) => _loadSummary());
                  },
                ),

                const SizedBox(height: 14),

                // ===== Summary =====
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: _loading
                      ? const Padding(
                          key: ValueKey("loading"),
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : _SummaryRow(
                          key: const ValueKey("summary"),
                          totalProduk: _totalProduk,
                          stokHabis: _stokHabis,
                          totalKategori: _totalKategori,
                        ),
                ),

                const SizedBox(height: 14),

                // ===== Quick action (secondary) =====
                _QuickActionPremium(
                  title: "Tambah Produk Baru",
                  subtitle: "Upload foto + simpan data produk ke Supabase",
                  icon: Icons.add_box_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddProductPage()),
                    ).then((_) => _loadSummary());
                  },
                ),

                const SizedBox(height: 18),

                const Text(
                  "Menu Admin",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 12),

                // ===== Menu Grid =====
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.07,
                  children: [
                    _MenuTilePremium(
                      icon: Icons.inventory_2_outlined,
                      title: "Kelola Produk",
                      subtitle: "Tambah • Edit • Hapus",
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A1B9A), Color(0xFFB56CFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ProductListPage()),
                        ).then((_) => _loadSummary());
                      },
                    ),
                    _MenuTilePremium(
                      icon: Icons.category_outlined,
                      title: "Kelola Kategori",
                      subtitle: "Atur koleksi",
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8E24AA), Color(0xFFFFA6E0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const CategoryListPage()),
                        ).then((_) => _loadSummary());
                      },
                    ),
                    _MenuTilePremium(
                      icon: Icons.info_outline_rounded,
                      title: "Tentang Toko",
                      subtitle: "Profil bisnis",
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3B1B72), Color(0xFFB95CFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
                        );
                      },
                    ),
                    _MenuTilePremium(
                      icon: Icons.support_agent_rounded,
                      title: "Kontak",
                      subtitle: "Customer support",
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5B2C83), Color(0xFFCE93D8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ContactScreen()),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Text(
                  "© ${DateTime.now().year} Maison Lilac • Admin",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.45),
                    fontSize: 12,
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

// =============================
// Background premium (tanpa package)
// =============================
class _PremiumBackground extends StatelessWidget {
  const _PremiumBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF7E8FF), Color(0xFFF3E1FF), Color(0xFFF8ECFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: _Blob(size: 230, color: Color(0xFFCE93D8)),
          ),
          Positioned(
            top: 80,
            right: -90,
            child: _Blob(size: 260, color: Color(0xFFB388FF)),
          ),
          Positioned(
            bottom: -110,
            left: -60,
            child: _Blob(size: 260, color: Color(0xFFFFB1E6)),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;

  const _Blob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.25,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// =============================
// Hero Header
// =============================
class _HeroHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String greeting;
  final bool loading;
  final VoidCallback onPrimary;

  const _HeroHeader({
    required this.title,
    required this.subtitle,
    required this.greeting,
    required this.loading,
    required this.onPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            height: 62,
            width: 62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFFCE93D8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.local_mall_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.55),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF2E0B4F),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.55),
                    fontSize: 12.5,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _Pill(
                      icon: Icons.verified_rounded,
                      label: "Premium",
                    ),
                    const SizedBox(width: 8),
                    _Pill(
                      icon: loading ? Icons.sync_rounded : Icons.cloud_done_rounded,
                      label: loading ? "Sync..." : "Connected",
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: loading ? null : onPrimary,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text("Tambah"),
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFF6A1B9A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Pill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.55),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF6A1B9A)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2E0B4F),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================
// Summary Row
// =============================
class _SummaryRow extends StatelessWidget {
  final int totalProduk;
  final int stokHabis;
  final int totalKategori;

  const _SummaryRow({
    super.key,
    required this.totalProduk,
    required this.stokHabis,
    required this.totalKategori,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            title: "Produk",
            value: "$totalProduk",
            icon: Icons.inventory_2_outlined,
            tint: const Color(0xFF6A1B9A),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryTile(
            title: "Stok Habis",
            value: "$stokHabis",
            icon: Icons.inventory_outlined,
            tint: const Color(0xFFB0005A),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryTile(
            title: "Kategori",
            value: "$totalKategori",
            icon: Icons.category_outlined,
            tint: const Color(0xFF3B1B72),
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color tint;

  const _SummaryTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: tint.withOpacity(0.12),
            ),
            child: Icon(icon, color: tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2E0B4F),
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

// =============================
// Quick Action Premium
// =============================
class _QuickActionPremium extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionPremium({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: _GlassCard(
        radius: 20,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF6A1B9A), Color(0xFFCE93D8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF2E0B4F),
                      )),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF6A1B9A)),
          ],
        ),
      ),
    );
  }
}

// =============================
// Menu Tile Premium
// =============================
class _MenuTilePremium extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _MenuTilePremium({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // subtle highlight
            Positioned(
              top: -40,
              right: -40,
              child: Opacity(
                opacity: 0.22,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18),
                      ),
                    ),
                    child: Icon(icon, size: 26, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.88),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================
// Glass Card helper
// =============================
class _GlassCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets padding;

  const _GlassCard({
    required this.child,
    required this.radius,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: Colors.white.withOpacity(0.62),
            border: Border.all(color: Colors.white.withOpacity(0.55)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 18,
                offset: const Offset(0, 12),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
