import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditCategoryPage extends StatefulWidget {
  final Map<String, dynamic> category; // {id, name, image_url}

  const EditCategoryPage({super.key, required this.category});

  @override
  State<EditCategoryPage> createState() => _EditCategoryPageState();
}

class _EditCategoryPageState extends State<EditCategoryPage> {
  final supabase = Supabase.instance.client;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController nameController;

  Uint8List? _newImageBytes; // gambar baru (kalau user pilih)
  bool isLoading = false;

  String? get _oldImageRaw => widget.category['image_url']?.toString();

  @override
  void initState() {
    super.initState();
    nameController =
        TextEditingController(text: (widget.category['name'] ?? '').toString());
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> _pickNewImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    setState(() {
      _newImageBytes = bytes;
    });
  }

  /// - kosong => null
  /// - http/https => pakai
  /// - selain itu dianggap path storage => ubah jadi public url
  String? _resolveImageUrl(String? raw) {
    final u = (raw ?? '').trim();
    if (u.isEmpty) return null;

    if (u.startsWith('http://') || u.startsWith('https://')) return u;

    return supabase.storage.from('category-images').getPublicUrl(u);
  }

  Future<String> _uploadCategoryImage(Uint8List bytes) async {
    final filePath = 'categories/${DateTime.now().millisecondsSinceEpoch}.jpg';

    await supabase.storage.from('category-images').uploadBinary(
      filePath,
      bytes,
      fileOptions: const FileOptions(
        upsert: true,
        contentType: 'image/jpeg',
      ),
    );

    return filePath; // simpan PATH di DB
  }

  /// opsional: hapus file lama kalau formatnya path storage (bukan URL)
  Future<void> _deleteOldIfStoragePath(String? raw) async {
    final u = (raw ?? '').trim();
    if (u.isEmpty) return;
    final isHttp = u.startsWith('http://') || u.startsWith('https://');
    if (isHttp) return;

    try {
      await supabase.storage.from('category-images').remove([u]);
    } catch (_) {
      // kalau gagal hapus, skip aja (nggak usah bikin update gagal)
    }
  }

  Future<void> updateCategory() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final name = nameController.text.trim();
    setState(() => isLoading = true);

    try {
      String? newImagePath = _oldImageRaw;

      // ✅ kalau user pilih gambar baru, upload dan update path
      if (_newImageBytes != null) {
        final uploadedPath = await _uploadCategoryImage(_newImageBytes!);
        newImagePath = uploadedPath;

        // ✅ optional: hapus gambar lama dari storage biar nggak numpuk
        await _deleteOldIfStoragePath(_oldImageRaw);
      }

      await supabase.from('categories').update({
        'name': name,
        'image_url': (newImagePath == null || newImagePath.trim().isEmpty)
            ? null
            : newImagePath,
      }).eq('id', widget.category['id']);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kategori berhasil diperbarui!")),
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

  Widget _previewBox() {
    final oldUrl = _resolveImageUrl(_oldImageRaw);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E5F5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1A3FF)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: _newImageBytes != null
                ? Image.memory(
                    _newImageBytes!,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  )
                : (oldUrl == null
                    ? Container(
                        width: 72,
                        height: 72,
                        color: const Color(0xFFE8C4FF),
                        child: const Icon(
                          Icons.image_not_supported,
                          color: Colors.white,
                          size: 32,
                        ),
                      )
                    : Image.network(
                        oldUrl,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: const Color(0xFFE8C4FF),
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      )),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _newImageBytes != null
                  ? "Preview gambar baru"
                  : (oldUrl == null ? "Belum ada gambar kategori" : "Gambar kategori saat ini"),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A148C),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: isLoading ? null : _pickNewImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text("Ganti"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7E8FF),
      appBar: AppBar(
        title: const Text(
          "Edit Kategori",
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
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFBA68C8), Color(0xFFE1BEE7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.edit, color: Colors.white, size: 26),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Perbarui data kategori\nNama & gambar kategori",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _previewBox(),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: nameController,
                      validator: (v) {
                        final s = (v ?? '').trim();
                        if (s.isEmpty) return "Nama kategori wajib diisi";
                        if (s.length < 3) return "Minimal 3 karakter";
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: "Nama Kategori",
                        filled: true,
                        fillColor: const Color(0xFFF3E5F5),
                        prefixIcon: const Icon(Icons.text_fields,
                            color: Colors.deepPurple),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : updateCategory,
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
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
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
          ],
        ),
      ),
    );
  }
}
