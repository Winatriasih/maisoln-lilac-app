import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  // ✅ Counter admin (tersimpan)
  int _counter = 0;
  bool _loadingCounter = true;

  // ✅ Statistik admin
  bool _loadingStats = true;
  int _totalProduk = 0;
  int _totalKategori = 0;
  int _totalStok = 0;
  double _nilaiStok = 0;

  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _loadCounter();
    _loadStats();

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      lowerBound: 0.9,
      upperBound: 1.15,
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // ======================
  // COUNTER ADMIN
  // ======================
  Future<void> _loadCounter() async {
    final res = await supabase
        .from('counters')
        .select('value')
        .eq('name', 'admin_profile_counter')
        .maybeSingle();

    if (!mounted) return;
    setState(() {
      _counter = res?['value'] ?? 0;
      _loadingCounter = false;
    });
  }

  Future<void> _incrementCounter() async {
    _anim.forward().then((_) => _anim.reverse());

    setState(() => _counter++);

    await supabase.from('counters').update({
      'value': _counter,
    }).eq('name', 'admin_profile_counter');
  }

  // ======================
  // ADMIN STATS
  // ======================
  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '0') ?? 0;
  }

  double _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '0') ?? 0.0;
  }

  String _rupiah(num value) {
    final s = value.toStringAsFixed(0);
    final chars = s.split('').reversed.toList();
    final out = <String>[];
    for (int i = 0; i < chars.length; i++) {
      out.add(chars[i]);
      if ((i + 1) % 3 == 0 && i != chars.length - 1) out.add('.');
    }
    return 'Rp ${out.reversed.join()}';
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);

    try {
      final products =
          await supabase.from('products').select('price, stock');
      final categories =
          await supabase.from('categories').select('id');

      int totalProduk = (products as List).length;
      int totalKategori = (categories as List).length;

      int totalStok = 0;
      double nilaiStok = 0;

      for (final p in products) {
        final price = _asDouble(p['price']);
        final stock = _asInt(p['stock']);
        totalStok += stock;
        nilaiStok += price * stock;
      }

      if (!mounted) return;
      setState(() {
        _totalProduk = totalProduk;
        _totalKategori = totalKategori;
        _totalStok = totalStok;
        _nilaiStok = nilaiStok;
        _loadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStats = false);
    }
  }

  // ======================
  // UI
  // ======================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F1FF),
      appBar: AppBar(
        title: const Text(
          "Profil Toko (Admin)",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A148C),
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF4A148C)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _loadStats();
              _loadCounter();
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 18),

            _title("Ringkasan Admin"),
            _card(const Text(
              "Halaman ini digunakan admin untuk memantau data toko, "
              "melihat statistik produk, kategori, stok, serta mencatat "
              "aktivitas admin yang tersimpan di database Supabase.",
              style: TextStyle(fontSize: 15, height: 1.6),
            )),

            const SizedBox(height: 22),

            _title("Statistik Toko"),
            const SizedBox(height: 10),

            _loadingStats
                ? const Center(child: CircularProgressIndicator())
                : _statsGrid(),

            const SizedBox(height: 26),

            // ✅ COUNTER ADMIN (pengganti LIKE)
            _counterSection(),

            const SizedBox(height: 30),
            _backButton(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF3D9FF), Color(0xFFF8E7FF)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Row(
        children: const [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.storefront_rounded,
              size: 42,
              color: Color(0xFF7B1FA2),
            ),
          ),
          SizedBox(width: 18),
          Expanded(
            child: Text(
              "Maison Lilac\nAdmin Dashboard",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A148C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsGrid() {
    return Column(
      children: [
        Row(
          children: [
            _stat("Produk", _totalProduk.toString(), Icons.inventory_2),
            const SizedBox(width: 12),
            _stat("Kategori", _totalKategori.toString(), Icons.category),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat("Total Stok", _totalStok.toString(),
                Icons.stacked_bar_chart),
            const SizedBox(width: 12),
            _stat("Nilai Stok", _rupiah(_nilaiStok), Icons.payments),
          ],
        ),
      ],
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF6A1B9A)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A148C),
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

  Widget _counterSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5E8FF), Color(0xFFE9D1FF)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: _anim,
            child: const Icon(Icons.analytics,
                size: 36, color: Color(0xFF8E24AA)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              _loadingCounter
                  ? "Memuat aktivitas admin..."
                  : "Aktivitas admin tercatat: $_counter",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A148C),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: _loadingCounter ? null : _incrementCounter,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8E24AA),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text("Tambah"),
          )
        ],
      ),
    );
  }

  Widget _title(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Color(0xFF4A148C),
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }

  Widget _backButton() {
    return OutlinedButton(
      onPressed: () => Navigator.pop(context),
      child: const Text("Kembali ke Dashboard"),
    );
  }
}
