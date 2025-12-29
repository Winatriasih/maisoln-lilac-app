import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LilacListPage extends StatefulWidget {
  const LilacListPage({super.key});

  @override
  State<LilacListPage> createState() => _LilacListPageState();
}

class _LilacListPageState extends State<LilacListPage> {
  final supabase = Supabase.instance.client;

  Future<List<dynamic>> fetchCategories() async {
    // ambil kategori (bukan products)
    return await supabase.from('categories').select().order('id');
  }

  Future<void> addCategory(String name, String imageUrl) async {
    await supabase.from('categories').insert({
      'name': name,
      'image_url': imageUrl.isEmpty ? null : imageUrl,
    });
  }

  Future<void> updateCategory(dynamic id, String name, String imageUrl) async {
    await supabase.from('categories').update({
      'name': name,
      'image_url': imageUrl.isEmpty ? null : imageUrl,
    }).eq('id', id);
  }

  Future<void> deleteCategory(dynamic id) async {
    await supabase.from('categories').delete().eq('id', id);
  }

  Future<void> _openCategoryForm({Map? category}) async {
    final nameC = TextEditingController(text: (category?['name'] ?? '').toString());
    final imageC = TextEditingController(text: (category?['image_url'] ?? '').toString());

    final isEdit = category != null;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF7E8FF),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  isEdit ? "Edit Kategori" : "Tambah Kategori",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A148C),
                  ),
                ),
                const SizedBox(height: 14),

                TextField(
                  controller: nameC,
                  decoration: InputDecoration(
                    labelText: "Nama Kategori",
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: imageC,
                  decoration: InputDecoration(
                    labelText: "Image URL (opsional)",
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.image_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFBA68C8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          "BATAL",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6A1B9A),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = nameC.text.trim();
                          final imageUrl = imageC.text.trim();

                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Nama kategori wajib diisi")),
                            );
                            return;
                          }

                          try {
                            if (isEdit) {
                              await updateCategory(category['id'], name, imageUrl);
                            } else {
                              await addCategory(name, imageUrl);
                            }
                            if (!mounted) return;
                            Navigator.pop(context, true);
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Error: $e")),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B1FA2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          isEdit ? "SIMPAN" : "TAMBAH",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );

    nameC.dispose();
    imageC.dispose();

    if (result == true) setState(() {});
  }

  Future<bool> _confirmDelete(String name) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Hapus Kategori?"),
            content: Text("Yakin mau hapus kategori: \"$name\" ?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Batal"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7E8FF),
      appBar: AppBar(
        title: const Text(
          "Kelola Kategori",
          style: TextStyle(
            color: Color(0xFF4A148C),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF4A148C)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context), // ✅ kembali
        ),
        actions: [
          IconButton(
            tooltip: "Tambah Kategori",
            icon: const Icon(Icons.add_box_outlined, color: Color(0xFF6A1B9A)),
            onPressed: () => _openCategoryForm(),
          ),
        ],
      ),

      body: FutureBuilder(
        future: fetchCategories(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurple),
            );
          }

          final categories = snapshot.data!;

          if (categories.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 90),
                child: Column(
                  children: [
                    const Icon(Icons.category_outlined,
                        size: 80, color: Colors.deepPurple),
                    const SizedBox(height: 16),
                    const Text(
                      "Belum ada kategori.",
                      style: TextStyle(
                        fontSize: 20,
                        color: Color(0xFF6A1B9A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Tambah kategori pertama untuk mengelompokkan produk.",
                      style: TextStyle(color: Colors.black.withOpacity(0.55)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _openCategoryForm(),
                      icon: const Icon(Icons.add),
                      label: const Text("Tambah Kategori"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B1FA2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final item = categories[index];
              final name = (item['name'] ?? '').toString();

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDFBFF), Color(0xFFEED9FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),

                  // FOTO KATEGORI (fungsi gambar tetap ada)
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: item['image_url'] != null
                        ? Image.network(
                            item['image_url'],
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _noImage(),
                          )
                        : _noImage(),
                  ),

                  // NAMA KATEGORI
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A148C),
                      fontSize: 18,
                      height: 1.2,
                    ),
                  ),

                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      "Tap untuk edit • Tekan lama untuk hapus",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black.withOpacity(0.55),
                      ),
                    ),
                  ),

                  // trailing admin action
                  trailing: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: Color(0xFF6A1B9A),
                  ),

                  // ✅ fungsi tetap: list tile tetap, sekarang dipakai untuk edit
                  onTap: () => _openCategoryForm(category: item),

                  // ✅ tambah fungsi admin: long press untuk delete
                  onLongPress: () async {
                    final ok = await _confirmDelete(name);
                    if (!ok) return;
                    try {
                      await deleteCategory(item['id']);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Kategori berhasil dihapus"),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      setState(() {});
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error: $e")),
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),

      // ✅ tombol tambah (fungsi tambah tetap ada)
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, size: 32),
        onPressed: () => _openCategoryForm(),
      ),
    );
  }

  Widget _noImage() {
    return Container(
      width: 60,
      height: 60,
      color: const Color(0xFFD1B3FF),
      child: const Icon(Icons.image_not_supported, color: Colors.white, size: 32),
    );
  }
}
