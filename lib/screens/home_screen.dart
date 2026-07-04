import 'package:flutter/material.dart';
import '../models/company_profile.dart';
import '../models/document.dart';
import '../services/storage_service.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';
import '../widgets/logo_image.dart';
import 'settings_screen.dart';
import 'document_editor_screen.dart';
import 'report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  CompanyProfile _profile = CompanyProfile();
  List<SavedDocument> _docs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _storage.loadProfile();
    final docs = await _storage.loadDocuments();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _docs = docs;
      _loading = false;
    });
  }

  String _autoNumber(DocType type) {
    final n = _docs.where((d) => d.data.docType == type).length + 1;
    final now = DateTime.now();
    return '${type.numberPrefix}/${now.year}/${n.toString().padLeft(3, '0')}';
  }

  Future<void> _newDocument(DocType type) async {
    final doc = DocumentData(
      docType: type,
      docNumber: _autoNumber(type),
      taxRate: _profile.taxRate,
      terms: type == DocType.delivery ? [] : List.of(_profile.defaultTerms),
    );
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentEditorScreen(profile: _profile, document: doc),
      ),
    );
    _load();
  }

  Future<void> _openDocument(SavedDocument saved) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DocumentEditorScreen(profile: _profile, document: saved.data, savedId: saved.id),
      ),
    );
    _load();
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SettingsScreen(profile: _profile)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: LogoImage(
                  dataUri: _profile.logoDataUri, width: 30, height: 30),
            ),
            const SizedBox(width: 10),
            const Text('Laksana Teknik'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportScreen()),
            ),
            icon: const Icon(Icons.insights_outlined),
            tooltip: 'Rekap Mutasi',
          ),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan Perusahaan',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _brandCard(),
                  const SizedBox(height: 20),
                  const Text('Buat Dokumen Baru',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _docTypeGrid(),
                  const SizedBox(height: 12),
                  _rekapCard(),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Text('Dokumen Terbaru',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      if (_docs.isNotEmpty)
                        Text('${_docs.length} dokumen',
                            style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_docs.isEmpty)
                    _emptyDocs()
                  else
                    ..._docs.map(_docTile),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _brandCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppColors.brand, AppColors.brandDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: LogoImage(
                dataUri: _profile.logoDataUri, width: 56, height: 56),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _profile.companyName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _profile.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _docTypeGrid() {
    final cards = [
      _DocTypeInfo(DocType.invoice, Icons.receipt_long, 'Tagihan pembayaran'),
      _DocTypeInfo(DocType.quote, Icons.request_quote, 'Penawaran harga'),
      _DocTypeInfo(DocType.delivery, Icons.local_shipping, 'Pengiriman barang'),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.82,
      children: cards.map((c) {
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _newDocument(c.type),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE1EAE1)),
            ),
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                      color: AppColors.pale, shape: BoxShape.circle),
                  child: Icon(c.icon, color: AppColors.brand, size: 26),
                ),
                const SizedBox(height: 8),
                Text(c.type.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
                Text(c.subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 10, color: Colors.grey.shade600)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _rekapCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportScreen()),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE1EAE1)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                  color: AppColors.pale, shape: BoxShape.circle),
              child: const Icon(Icons.insights,
                  color: AppColors.brand, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rekap Mutasi',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('Ringkasan dokumen & nilai per bulan / per tahun',
                      style: TextStyle(
                          fontSize: 11.5, color: Colors.grey.shade600)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _emptyDocs() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1EAE1)),
      ),
      child: Column(
        children: [
          Icon(Icons.folder_open_outlined,
              size: 42, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text('Belum ada dokumen tersimpan',
              style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _docTile(SavedDocument saved) {
    final d = saved.data;
    final icon = switch (d.docType) {
      DocType.invoice => Icons.receipt_long,
      DocType.quote => Icons.request_quote,
      DocType.delivery => Icons.local_shipping,
    };
    final subtitle = d.docType.hasPricing
        ? 'Rp ${rupiah(d.totalAmount)} • ${tanggalIndo(d.date)}'
        : tanggalIndo(d.date);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.pale,
          child: Icon(icon, color: AppColors.brand),
        ),
        title: Text(
          '${d.docType.label} • ${d.docNumber.isEmpty ? '-' : d.docNumber}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${d.clientCompany.isNotEmpty ? d.clientCompany : (d.clientName.isNotEmpty ? d.clientName : 'Tanpa klien')}\n$subtitle',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'open') _openDocument(saved);
            if (v == 'delete') {
              await _storage.deleteDocument(saved.id);
              _load();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'open', child: Text('Buka')),
            PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
        onTap: () => _openDocument(saved),
      ),
    );
  }
}

class _DocTypeInfo {
  final DocType type;
  final IconData icon;
  final String subtitle;
  _DocTypeInfo(this.type, this.icon, this.subtitle);
}
