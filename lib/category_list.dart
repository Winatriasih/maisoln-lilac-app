import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'add_category.dart';
import 'edit_category.dart';

class CategoryListPage extends StatefulWidget {
  const CategoryListPage({super.key});

  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> {
  final supabase = Supabase.instance.client;

  late Future<List<dynamic>> _futureCategories;

  @override
  void initState() {
    super.initState();
    _futureCategories = fetchCategories();
  }

  Future<List<dynamic>> fetchCategories() async {
    return await supabase
        .from('categories')
        .select('id, name, image_url')
        .order('name');
  }

  Future<void> _reload() async {
    setState(() {
      _futureCategories = fetchCategories();
    });
  }

  Future<void> deleteCategory(dynamic id) async {
    await supabase.from('categories').delete().eq('id', id);
  }

  Future<bool> _confirmDelete(BuildContext context, String name) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Hapus Kategori?"),
            content: Text(
              "Yakin mau hapus kategori: \"$name\" ?\n\n"
              "Catatan: Produk yang pakai kategori ini akan jadi Tanpa Kategori (category_id null).",
            ),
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

  Widget _imgOrIcon(String? url) {
    String u = (url ?? '').trim();

    if (u.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFFE8C4FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.image_not_supported,
          color: Colors.white,
          size: 26,
        ),
      );
    }

    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = supabase.storage.from('category-images').getPublicUrl(u);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        u,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFE8C4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) {
          return Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFE8C4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 26,
            ),
          );
        },
      ),
    );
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
          "Kelola Kategori",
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
            tooltip: "Tambah Kategori",
            icon: const Icon(Icons.add_box_outlined, color: Color(0xFF6A1B9A)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddCategoryPage()),
              ).then((_) => _reload());
            },
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _futureCategories,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurple),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text("Gagal memuat data: ${snapshot.error}"));
          }

          final categories = snapshot.data ?? [];
          if (categories.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 100),
                child: Text(
                  "Belum ada kategori.\nTekan tombol + untuk menambah.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: Color(0xFF6A1B9A),
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final c = categories[index] as Map;
                final name = (c['name'] ?? '').toString();
                final imageUrl = c['image_url']?.toString();

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditCategoryPage(
                          category: Map<String, dynamic>.from(c),
                        ),
                      ),
                    ).then((_) => _reload());
                  },
                  onLongPress: () async {
                    final ok = await _confirmDelete(context, name);
                    if (!ok) return;

                    try {
                      await deleteCategory(c['id']);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Kategori berhasil dihapus"),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      await _reload();
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Gagal hapus: $e")),
                      );
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFF2D7FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.14),
                          blurRadius: 12,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _imgOrIcon(imageUrl),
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
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6A1B9A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Tap untuk edit • Tekan lama untuk hapus",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black.withOpacity(0.45),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: "Edit",
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.deepPurple,
                            size: 22,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditCategoryPage(
                                  category: Map<String, dynamic>.from(c),
                                ),
                              ),
                            ).then((_) => _reload());
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, size: 32),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCategoryPage()),
          ).then((_) => _reload());
        },
      ),
    );
  }
}
