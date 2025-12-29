import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final descController = TextEditingController();
  final imageUrlController = TextEditingController(); // manual url (opsional)

  final supabase = Supabase.instance.client;

  bool isLoading = false;
  bool isLoadingCategories = true;

  List<Map<String, dynamic>> categories = [];
  String? selectedCategoryId;

  // ✅ web-safe image picker
  final ImagePicker _picker = ImagePicker();
  Uint8List? _imageBytes; // preview + upload binary
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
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

      if (categories.isNotEmpty) {
        selectedCategoryId ??= categories.first['id'].toString();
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
  // ✅ PILIH GAMBAR DARI GALERI (WEB SAFE)
  // ===============================
  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    setState(() {
      _imageBytes = bytes;
    });
  }

  void _removePickedImage() {
    setState(() {
      _imageBytes = null;
    });
  }

  // ===============================
  // ✅ UPLOAD KE SUPABASE STORAGE (WEB SAFE)
  // Bucket: product-images (PUBLIC)
  // Disimpan ke DB: PATH (bukan public url)
  // ===============================
  Future<String?> _uploadImageToStorage() async {
    if (_imageBytes == null) return null;

    setState(() => _uploadingImage = true);

    try {
      final filePath = 'products/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabase.storage.from('product-images').uploadBinary(
            filePath,
            _imageBytes!,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      return filePath; // simpan path ke DB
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
  // ✅ SIMPAN PRODUK
  // ===============================
  Future<void> addProduct() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    if (selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kategori wajib dipilih")),
      );
      return;
    }

    final name = nameController.text.trim();
    final price = _parsePrice(priceController.text);
    final stock = _parseStock(stockController.text);
    final description = descController.text.trim();
    final manualUrl = imageUrlController.text.trim();

    setState(() => isLoading = true);

    try {
      String? finalImageValue;

      // PRIORITAS 1: pilih gambar -> upload -> simpan PATH
      if (_imageBytes != null) {
        finalImageValue = await _uploadImageToStorage();
      }

      // PRIORITAS 2: manual url (kalau user isi dan tidak upload)
      finalImageValue ??= manualUrl.isEmpty ? null : manualUrl;

      await supabase.from('products').insert({
        'name': name,
        'price': price,
        'stock': stock,
        'description': description.isEmpty ? null : description,
        'image_url': finalImageValue,
        'category_id': selectedCategoryId,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Produk berhasil ditambahkan!")),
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

    return Scaffold(
      backgroundColor: const Color(0xFFF7E8FF),
      appBar: AppBar(
        title: const Text(
          "Tambah Produk",
          style: TextStyle(
            color: Color(0xFF4A148C),
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF4A148C)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE1BEE7), Color(0xFFD8B4FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 14,
                    color: Colors.purple.withOpacity(0.22),
                    offset: const Offset(0, 6),
                  )
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.add_circle_outline_rounded,
                        size: 30, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Tambah Produk Baru",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          "Lengkapi data produk + pilih kategori + upload gambar.",
                          style: TextStyle(
                              fontSize: 12.5,
                              height: 1.25,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.purple.withOpacity(0.14),
                    offset: const Offset(0, 8),
                  )
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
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
                                : (val) =>
                                    setState(() => selectedCategoryId = val),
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

                    // ✅ PILIH GAMBAR (WEB SAFE)
                    InkWell(
                      onTap: disableAll ? null : _pickImage,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        height: 160,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3E5F5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFCE93D8)),
                        ),
                        child: _imageBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.memory(
                                  _imageBytes!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.image_outlined,
                                      size: 44, color: Colors.deepPurple),
                                  SizedBox(height: 10),
                                  Text(
                                    "Tap untuk pilih gambar (Storage)",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF6A1B9A)),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    "Gambar akan di-upload ke Supabase Storage",
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.black54),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    if (_imageBytes != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Gambar dipilih ✅",
                              style: TextStyle(
                                color: Colors.deepPurple.shade700,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: disableAll ? null : _removePickedImage,
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            label: const Text("Hapus",
                                style: TextStyle(color: Colors.red)),
                          )
                        ],
                      ),
                    ],
                    if (_uploadingImage) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 14),

                    _inputField(
                      controller: nameController,
                      label: "Nama Produk",
                      icon: Icons.shopping_bag_rounded,
                      validator: (v) {
                        final s = (v ?? "").trim();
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
                        final s = (v ?? "").trim();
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
                      icon: Icons.inventory_2_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final s = (v ?? "").trim();
                        if (s.isEmpty) return "Stok wajib diisi";
                        final stock = _parseStock(s);
                        if (stock < 0) return "Stok tidak boleh minus";
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    _inputField(
                      controller: imageUrlController,
                      label: "Image URL (opsional) - kalau tidak upload",
                      icon: Icons.link_outlined,
                      keyboardType: TextInputType.url,
                      validator: (v) {
                        final s = (v ?? "").trim();
                        if (s.isEmpty) return null;
                        final ok = s.startsWith("http://") ||
                            s.startsWith("https://");
                        if (!ok) return "URL harus diawali http:// atau https://";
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

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                disableAll ? null : () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side:
                                  const BorderSide(color: Color(0xFFBA68C8)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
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
                            onPressed: disableAll ? null : addProduct,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7B1FA2),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 6,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    "SIMPAN",
                                    style: TextStyle(
                                      fontSize: 16,
                                      letterSpacing: 0.6,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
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
        filled: true,
        fillColor: const Color(0xFFF3E5F5),
        prefixIcon: Icon(icon, color: Colors.deepPurple),
        labelStyle: const TextStyle(color: Color(0xFF7B1FA2)),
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
