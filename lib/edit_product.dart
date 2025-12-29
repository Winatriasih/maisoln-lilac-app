import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProductPage extends StatefulWidget {
  final Map product;

  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController stockController;
  late TextEditingController descController;
  late TextEditingController imageUrlController;

  bool isLoading = false;
  bool isLoadingCategories = true;

  List<Map<String, dynamic>> categories = [];
  String? selectedCategoryId;

  // ✅ web-safe image picker
  final ImagePicker _picker = ImagePicker();
  Uint8List? _newImageBytes;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();

    nameController =
        TextEditingController(text: (widget.product['name'] ?? '').toString());
    priceController =
        TextEditingController(text: (widget.product['price'] ?? '').toString());
    stockController =
        TextEditingController(text: (widget.product['stock'] ?? '').toString());
    descController = TextEditingController(
        text: (widget.product['description'] ?? '').toString());
    imageUrlController = TextEditingController(
        text: (widget.product['image_url'] ?? '').toString());

    selectedCategoryId = widget.product['category_id']?.toString();
    _loadCategories();
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    stockController.dispose();
    descController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => isLoadingCategories = true);
    try {
      final data =
          await supabase.from('categories').select('id, name').order('name');
      categories =
          (data as List).map((e) => Map<String, dynamic>.from(e)).toList();

      if (selectedCategoryId == null && categories.isNotEmpty) {
        selectedCategoryId = categories.first['id'].toString();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal memuat kategori: $e")),
      );
    } finally {
      if (mounted) setState(() => isLoadingCategories = false);
    }
  }

  double _parsePrice(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll('Rp', '')
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll(' ', '');
    return double.tryParse(cleaned) ?? 0;
  }

  int _parseStock(String raw) {
    final cleaned = raw.trim().replaceAll(' ', '');
    return int.tryParse(cleaned) ?? 0;
  }

  // ===============================
  // ✅ PILIH GAMBAR BARU (WEB SAFE)
  // ===============================
  Future<void> _pickNewImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    setState(() {
      _newImageBytes = bytes;
    });
  }

  void _removePickedImage() {
    setState(() => _newImageBytes = null);
  }

  /// kalau `image_url` adalah path storage, ubah jadi public url
  String? _resolveImageUrl(String? raw) {
    final u = (raw ?? '').trim();
    if (u.isEmpty) return null;

    if (u.startsWith('http://') || u.startsWith('https://')) return u;

    // kalau path storage -> public url
    return supabase.storage.from('product-images').getPublicUrl(u);
  }

  // ===============================
  // ✅ UPLOAD KE STORAGE (WEB SAFE)
  // simpan: PATH (bukan public url)
  // ===============================
  Future<String?> _uploadImageToStorage() async {
    if (_newImageBytes == null) return null;

    setState(() => _uploadingImage = true);

    try {
      final filePath = 'products/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabase.storage.from('product-images').uploadBinary(
            filePath,
            _newImageBytes!,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      return filePath;
    } catch (e) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal upload gambar: $e")),
      );
      return null;
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  // ===============================
  // ✅ UPDATE PRODUK
  // ===============================
  Future<void> updateProduct() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    if (selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kategori wajib dipilih")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final name = nameController.text.trim();
      final price = _parsePrice(priceController.text);
      final stock = _parseStock(stockController.text);
      final desc = descController.text.trim();

      final manualUrl = imageUrlController.text.trim();

      String? finalImageValue;

      // ✅ kalau user pilih gambar baru -> upload -> simpan PATH
      if (_newImageBytes != null) {
        finalImageValue = await _uploadImageToStorage();
        // tampilkan pathnya di field biar kelihatan dia berubah (optional)
        if (finalImageValue != null) {
          imageUrlController.text = finalImageValue;
        }
      }

      // kalau tidak upload, pakai isi field (bisa url atau path, atau kosong)
      finalImageValue ??= manualUrl.isEmpty ? null : manualUrl;

      await supabase.from('products').update({
        'name': name,
        'price': price,
        'stock': stock,
        'description': desc.isEmpty ? null : desc,
        'image_url': finalImageValue,
        'category_id': selectedCategoryId,
      }).eq('id', widget.product['id']);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Produk berhasil diperbarui!")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAll = isLoading || _uploadingImage;

    // preview current image (dari field: url/path)
    final currentPreviewUrl = _resolveImageUrl(imageUrlController.text);

    return Scaffold(
      backgroundColor: const Color(0xFFF7E8FF),
      appBar: AppBar(
        title: const Text(
          "Edit Produk",
          style: TextStyle(
            color: Color(0xFF4A148C),
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF6A1B9A)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.14),
                blurRadius: 12,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // ✅ preview gambar sekarang (atau gambar baru kalau dipilih)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _newImageBytes != null
                      ? Image.memory(
                          _newImageBytes!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : (currentPreviewUrl != null
                          ? Image.network(
                              currentPreviewUrl,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 160,
                                width: double.infinity,
                                alignment: Alignment.center,
                                color: const Color(0xFFF3E5F5),
                                child: const Text("Gambar gagal dimuat"),
                              ),
                            )
                          : Container(
                              height: 160,
                              width: double.infinity,
                              alignment: Alignment.center,
                              color: const Color(0xFFF3E5F5),
                              child: const Text("Belum ada gambar"),
                            )),
                ),
                const SizedBox(height: 12),

                // ✅ pilih gambar baru
                InkWell(
                  onTap: disableAll ? null : _pickNewImage,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E5F5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFCE93D8)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.photo_library_outlined,
                            size: 36, color: Colors.deepPurple),
                        SizedBox(height: 8),
                        Text(
                          "Tap untuk pilih gambar baru (Storage)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6A1B9A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_newImageBytes != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Gambar baru dipilih ✅ (akan diupload saat simpan)",
                          style: TextStyle(
                            color: Colors.deepPurple.shade700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: disableAll ? null : _removePickedImage,
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        label: const Text("Batal",
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ],
                if (_uploadingImage) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 14),

                // ✅ dropdown kategori
                isLoadingCategories
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: LinearProgressIndicator(),
                      )
                    : DropdownButtonFormField<String>(
                        value: selectedCategoryId,
                        items: categories
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c['id'].toString(),
                                child: Text(c['name'].toString()),
                              ),
                            )
                            .toList(),
                        onChanged: disableAll
                            ? null
                            : (val) => setState(() => selectedCategoryId = val),
                        validator: (v) => (v == null || v.isEmpty)
                            ? "Kategori wajib dipilih"
                            : null,
                        decoration: InputDecoration(
                          labelText: "Kategori",
                          filled: true,
                          fillColor: const Color(0xFFF3E5F5),
                          prefixIcon: const Icon(Icons.category_outlined,
                              color: Colors.deepPurple),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                const SizedBox(height: 14),

                _inputField(
                  controller: nameController,
                  label: "Nama Produk",
                  icon: Icons.shopping_bag_outlined,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return "Nama produk wajib diisi";
                    if (s.length < 3) return "Nama minimal 3 karakter";
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _inputField(
                  controller: priceController,
                  label: "Harga (contoh: 150000)",
                  icon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return "Harga wajib diisi";
                    final price = _parsePrice(s);
                    if (price <= 0) return "Harga harus lebih dari 0";
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _inputField(
                  controller: stockController,
                  label: "Stok (contoh: 12)",
                  icon: Icons.inventory_2_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return "Stok wajib diisi";
                    final stock = _parseStock(s);
                    if (stock < 0) return "Stok tidak boleh minus";
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // ✅ manual url/path tetap ada
                _inputField(
                  controller: imageUrlController,
                  label: "Image URL / Path Storage (opsional)",
                  icon: Icons.link_outlined,
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final s = (v ?? "").trim();
                    if (s.isEmpty) return null;

                    // boleh url http/https
                    if (s.startsWith("http://") || s.startsWith("https://")) {
                      return null;
                    }

                    // boleh path storage, minimal ada "/"
                    if (!s.contains('/')) {
                      return "Isi URL (http/https) atau path storage (contoh: products/gambar.jpg)";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _inputField(
                  controller: descController,
                  label: "Deskripsi (opsional)",
                  icon: Icons.description_outlined,
                  maxLines: 3,
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: disableAll ? null : updateProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B1FA2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 6,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            "SIMPAN PERUBAHAN",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.6,
                            ),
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

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepPurple),
        filled: true,
        fillColor: const Color(0xFFF3E5F5),
        labelStyle: const TextStyle(color: Color(0xFF6A1B9A)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD1A3FF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF8E24AA), width: 2),
        ),
      ),
    );
  }
}
