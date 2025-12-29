import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'add_product.dart';
import 'edit_product.dart';
import 'detail_product_page.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final supabase = Supabase.instance.client;

  final _searchController = TextEditingController();
  String _query = "";

  List<Map<String, dynamic>> _categories = [];
  String _selectedCategory = 'all';
  bool _loadingCategories = true;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final data =
          await supabase.from('categories').select('id, name').order('name');

      if (!mounted) return;

      setState(() {
        _categories =
            (data as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _loadingCategories = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCategories = false);
    }
  }

  Future<List<dynamic>> fetchProducts() async {
    return await supabase
        .from('products')
        .select(
          'id, name, price, stock, description, image_url, category_id, categories(name)',
        )
        .order('id');
  }

  Future<void> deleteProduct(dynamic id) async {
    await supabase.from('products').delete().eq('id', id);
  }

  Future<bool> _confirmDelete(BuildContext context, String name) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Hapus Produk?"),
            content: Text("Yakin mau hapus produk: \"$name\" ?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Hapus"),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF7E8FF);
    const dark = Color(0xFF4A148C);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Kelola Produk",
          style: TextStyle(
            color: dark,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF6A1B9A)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: "Tambah Produk",
            icon:
                const Icon(Icons.add_box_outlined, color: Color(0xFF6A1B9A)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddProductPage()),
              ).then((_) => setState(() {}));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // SEARCH
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) =>
                  setState(() => _query = val.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: "Cari produk (nama)...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = "");
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // FILTER KATEGORI
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _loadingCategories
                ? const LinearProgressIndicator()
                : DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: InputDecoration(
                      labelText: "Filter Kategori",
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.category_outlined),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text("Semua Kategori"),
                      ),
                      ..._categories.map(
                        (c) => DropdownMenuItem(
                          value: c['id'].toString(),
                          child: Text(c['name'].toString()),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedCategory = val ?? 'all');
                    },
                  ),
          ),

          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: fetchProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.deepPurple),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text("Gagal memuat data: ${snapshot.error}"),
                  );
                }

                final productsRaw = snapshot.data ?? [];
                if (productsRaw.isEmpty) return _emptyState();

                // FILTER: search + kategori
                final products = productsRaw.where((p) {
                  final name = (p['name'] ?? '').toString().toLowerCase();
                  final matchSearch = _query.isEmpty || name.contains(_query);

                  final matchCategory = _selectedCategory == 'all' ||
                      p['category_id']?.toString() == _selectedCategory;

                  return matchSearch && matchCategory;
                }).toList();

                // ✅ SUMMARY ADMIN
                final totalProduk = products.length;
                int totalStok = 0;
                double totalNilaiStok = 0;

                for (final p in products) {
                  final stockRaw = p['stock'];
                  final stock = stockRaw is int
                      ? stockRaw
                      : int.tryParse(stockRaw?.toString() ?? '0') ?? 0;

                  final priceRaw = p['price'];
                  final price = priceRaw is num
                      ? priceRaw.toDouble()
                      : double.tryParse(priceRaw?.toString() ?? '0') ?? 0;

                  totalStok += stock;
                  totalNilaiStok += (price * stock);
                }

                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                    children: [
                      _SummaryBar(
                        totalProduk: totalProduk,
                        totalStok: totalStok,
                        totalNilaiStok: totalNilaiStok,
                      ),
                      const SizedBox(height: 12),
                      ...products.map(
                        (p) => _ProductCard(
                          supabase: supabase,
                          product: p,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailProductPage(product: p),
                              ),
                            ).then((_) => setState(() {}));
                          },
                          onEdit: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditProductPage(product: p),
                              ),
                            ).then((_) => setState(() {}));
                          },
                          onDelete: () async {
                            final ok = await _confirmDelete(
                              context,
                              (p['name'] ?? '').toString(),
                            );
                            if (!ok) return;

                            try {
                              await deleteProduct(p['id']);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Produk berhasil dihapus"),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              setState(() {});
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Gagal hapus: $e")),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, size: 32),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddProductPage()),
          ).then((_) => setState(() {}));
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 110),
        child: Column(
          children: const [
            Icon(Icons.inventory_2_outlined,
                size: 90, color: Colors.deepPurple),
            SizedBox(height: 18),
            Text(
              "Belum ada produk",
              style: TextStyle(
                fontSize: 22,
                color: Color(0xFF4A148C),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              "Tekan tombol + untuk menambah produk pertama.",
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int totalProduk;
  final int totalStok;
  final double totalNilaiStok;

  const _SummaryBar({
    required this.totalProduk,
    required this.totalStok,
    required this.totalNilaiStok,
  });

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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF2D7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.14),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(child: _miniStat("Produk", "$totalProduk")),
          const SizedBox(width: 10),
          Expanded(child: _miniStat("Total Stok", "$totalStok")),
          const SizedBox(width: 10),
          Expanded(child: _miniStat("Nilai Stok", _rupiah(totalNilaiStok))),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final SupabaseClient supabase;
  final Map product;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductCard({
    required this.supabase,
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  String? _resolveImageUrl(dynamic raw) {
    final u = (raw ?? '').toString().trim();
    if (u.isEmpty) return null;

    if (u.startsWith('http://') || u.startsWith('https://')) return u;

    return supabase.storage.from('product-images').getPublicUrl(u);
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

  double _asDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  int _asInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    return int.tryParse(v.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final name = (product['name'] ?? '').toString();
    final priceNum = _asDouble(product['price']);
    final stockNum = _asInt(product['stock']);
    final desc = (product['description'] ?? '').toString();

    final img = _resolveImageUrl(product['image_url']);
    final categoryName =
        (product['categories']?['name'] ?? 'Tanpa Kategori').toString();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFF2D7FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.18),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: (img != null)
                    ? Image.network(
                        img,
                        width: 86,
                        height: 86,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _noImage(),
                      )
                    : _noImage(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6A1B9A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E5F5),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: const Color(0xFFCE93D8)),
                      ),
                      child: Text(
                        "Kategori: $categoryName",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6A1B9A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // ✅ HARGA RUPIAH
                    Text("Harga: ${_rupiah(priceNum)}"),
                    Text("Stok: $stockNum"),

                    if (desc.isNotEmpty && desc != 'null')
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          desc,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54),
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit,
                        color: Colors.deepPurple, size: 26),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete,
                        color: Colors.red, size: 26),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _noImage() {
    return Container(
      width: 86,
      height: 86,
      color: const Color(0xFFE8C4FF),
      child: const Icon(Icons.image_not_supported,
          size: 38, color: Colors.white),
    );
  }
}
