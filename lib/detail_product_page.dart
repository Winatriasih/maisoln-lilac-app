import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'edit_product.dart';

class DetailProductPage extends StatelessWidget {
  final Map product;

  const DetailProductPage({super.key, required this.product});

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

  String? _resolveProductImageUrl(SupabaseClient supabase, dynamic raw) {
    final u = (raw ?? '').toString().trim();
    if (u.isEmpty) return null;

    // kalau sudah URL, langsung pakai
    if (u.startsWith('http://') || u.startsWith('https://')) return u;

    // kalau path storage, jadikan public URL dari bucket product-images
    return supabase.storage.from('product-images').getPublicUrl(u);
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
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
    final supabase = Supabase.instance.client;

    final name = (product['name'] ?? '').toString();
    final price = (product['price'] ?? 0).toDouble();
    final stock = (product['stock'] ?? 0).toInt();
    final description =
        (product['description'] ?? "Tidak ada deskripsi.").toString();

    final nilaiStok = price * stock;

    final imageUrl = _resolveProductImageUrl(supabase, product['image_url']);

    return Scaffold(
      backgroundColor: const Color(0xFFF7E8FF),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A148C),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF6A1B9A)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: "Edit Produk",
            icon: const Icon(Icons.edit, color: Color(0xFF6A1B9A)),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProductPage(product: product),
                ),
              );
              if (context.mounted) Navigator.pop(context, true);
            },
          ),
          IconButton(
            tooltip: "Hapus Produk",
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () async {
              final ok =
                  await _confirmDelete(context, name.isEmpty ? "produk ini" : name);
              if (!ok) return;

              try {
                await supabase.from('products').delete().eq('id', product['id']);

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Produk berhasil dihapus"),
                    backgroundColor: Colors.redAccent,
                  ),
                );

                Navigator.pop(context, true);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Gagal hapus: $e")),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto Produk
            Center(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl,
                          width: 280,
                          height: 280,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _noImage(),
                        )
                      : _noImage(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Nama
            Text(
              name,
              style: const TextStyle(
                fontSize: 26,
                color: Color(0xFF4A148C),
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),

            // Info Harga, Stok, Nilai Stok
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFFF9EEFF), Color(0xFFE3C8FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.13),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  )
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _infoItem("Harga", _rupiah(price)),
                      _infoItem("Stok", "$stock"),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _infoItem(
                          "Nilai Stok (Harga × Stok)",
                          _rupiah(nilaiStok),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              "Deskripsi Produk",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A148C),
              ),
            ),
            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 6),
                  )
                ],
              ),
              child: Text(
                description,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
            ),

            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditProductPage(product: product),
                        ),
                      );
                      if (context.mounted) Navigator.pop(context, true);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text("EDIT"),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFBA68C8)),
                      foregroundColor: const Color(0xFF6A1B9A),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await _confirmDelete(
                          context, name.isEmpty ? "produk ini" : name);
                      if (!ok) return;

                      try {
                        await supabase
                            .from('products')
                            .delete()
                            .eq('id', product['id']);

                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Produk berhasil dihapus"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );

                        Navigator.pop(context, true);
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Gagal hapus: $e")),
                        );
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text("HAPUS"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            color: Color(0xFF6A1B9A),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _noImage() {
    return Container(
      width: 280,
      height: 280,
      color: const Color(0xFFDCC3FF),
      child: const Icon(
        Icons.image_not_supported,
        color: Colors.white,
        size: 100,
      ),
    );
  }
}
