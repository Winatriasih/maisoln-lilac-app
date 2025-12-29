import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final supabase = Supabase.instance.client;

  // ✅ data operasional (bisa kamu ubah)
  final String storeName = "Maison Lilac";
  final String adminEmail = "admin@maisonlilac.com";
  final String adminPhone = "+62 812-3456-7890";
  final String storeAddress =
      "Jl. Contoh No. 123, Kota Kamu, Indonesia";
  final String storeHours = "Senin - Sabtu • 09.00 - 21.00";

  bool _loadingStatus = true;
  bool _isOpen = true; // default

  @override
  void initState() {
    super.initState();
    _loadStoreStatus();
  }

  Future<void> _loadStoreStatus() async {
    try {
      final res = await supabase
          .from('counters')
          .select('value')
          .eq('name', 'store_open')
          .maybeSingle();

      final value = res?['value'] ?? 1;

      if (!mounted) return;
      setState(() {
        _isOpen = (value == 1);
        _loadingStatus = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStatus = false);
    }
  }

  Future<void> _saveStoreStatus(bool open) async {
    setState(() => _isOpen = open);

    // simpan 1/0
    await supabase.from('counters').update({
      'value': open ? 1 : 0,
    }).eq('name', 'store_open');

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(open ? "Status toko: BUKA" : "Status toko: TUTUP"),
      ),
    );
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("$label berhasil disalin")),
    );
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal membuka aplikasi")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF8F1FF);
    const dark = Color(0xFF4A148C);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text(
          "Kontak & Operasional (Admin)",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: dark),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: _loadStoreStatus,
            icon: const Icon(Icons.refresh, color: dark),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _headerCard(),
            const SizedBox(height: 16),

            _statusCard(),
            const SizedBox(height: 16),

            _infoCard(
              title: "Kontak Admin",
              icon: Icons.support_agent_rounded,
              children: [
                _infoRow(
                  label: "Email",
                  value: adminEmail,
                  onCopy: () => _copy("Email", adminEmail),
                  onOpen: () => _launch("mailto:$adminEmail"),
                ),
                _divider(),
                _infoRow(
                  label: "Telepon",
                  value: adminPhone,
                  onCopy: () => _copy("Telepon", adminPhone),
                  onOpen: () => _launch("tel:$adminPhone"),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _infoCard(
              title: "Alamat & Jam Operasional",
              icon: Icons.storefront_rounded,
              children: [
                _infoRow(
                  label: "Alamat",
                  value: storeAddress,
                  onCopy: () => _copy("Alamat", storeAddress),
                  onOpen: () => _launch(
                    "https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(storeAddress)}",
                  ),
                ),
                _divider(),
                _infoRow(
                  label: "Jam Operasional",
                  value: storeHours,
                  onCopy: () => _copy("Jam Operasional", storeHours),
                  onOpen: null,
                ),
              ],
            ),

            const SizedBox(height: 22),

            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text("Kembali ke Dashboard"),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF7B1FA2),
                side: const BorderSide(color: Color(0xFF7B1FA2)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF3D9FF), Color(0xFFF8E7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white,
            child: Icon(Icons.contact_phone_rounded,
                color: Color(0xFF7B1FA2), size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              "$storeName\nPanel Admin • Kontak & Operasional",
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF4A148C),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.10),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E5F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCE93D8)),
            ),
            child: Icon(
              _isOpen ? Icons.lock_open_rounded : Icons.lock_rounded,
              color: const Color(0xFF6A1B9A),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _loadingStatus
                  ? "Memuat status toko..."
                  : (_isOpen ? "Status Toko: BUKA" : "Status Toko: TUTUP"),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A148C),
              ),
            ),
          ),
          if (_loadingStatus)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Switch(
              value: _isOpen,
              onChanged: (val) => _saveStoreStatus(val),
            ),
        ],
      ),
    );
  }

  Widget _infoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.10),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF6A1B9A)),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4A148C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow({
    required String label,
    required String value,
    required VoidCallback onCopy,
    VoidCallback? onOpen,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A148C),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: "Salin",
          onPressed: onCopy,
          icon: const Icon(Icons.copy_rounded, size: 20),
          color: const Color(0xFF6A1B9A),
        ),
        if (onOpen != null)
          IconButton(
            tooltip: "Buka",
            onPressed: onOpen,
            icon: const Icon(Icons.open_in_new_rounded, size: 20),
            color: const Color(0xFF6A1B9A),
          ),
      ],
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        height: 1,
        color: Colors.black12,
      ),
    );
  }
}
