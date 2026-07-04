import 'package:flutter/material.dart';
import '../models/company_profile.dart';
import '../models/document.dart';
import '../services/storage_service.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';
import '../widgets/item_editor_sheet.dart';
import 'preview_screen.dart';

class DocumentEditorScreen extends StatefulWidget {
  final CompanyProfile profile;
  final DocumentData document;
  final String? savedId;

  const DocumentEditorScreen({
    super.key,
    required this.profile,
    required this.document,
    this.savedId,
  });

  @override
  State<DocumentEditorScreen> createState() => _DocumentEditorScreenState();
}

class _DocumentEditorScreenState extends State<DocumentEditorScreen> {
  final _storage = StorageService();
  late DocumentData d = widget.document;
  String? _savedId;

  late final _docNumber = TextEditingController(text: d.docNumber);
  late final _poRef = TextEditingController(text: d.poRef);
  late final _subtitle = TextEditingController(text: d.docSubtitle);
  late final _clientCompany = TextEditingController(text: d.clientCompany);
  late final _clientName = TextEditingController(text: d.clientName);
  late final _clientAddress = TextEditingController(text: d.clientAddress);
  late final _clientPhone = TextEditingController(text: d.clientPhone);
  late final _project = TextEditingController(text: d.projectName);
  late final _globalDisc =
      TextEditingController(text: d.globalDiscount == 0 ? '' : angka(d.globalDiscount));
  late final _tax = TextEditingController(text: angka(d.taxRate));
  late final _dp = TextEditingController(text: angka(d.dpPercent));
  late final _pelunasan = TextEditingController(text: angka(d.pelunasanPercent));
  late final _terms = TextEditingController(text: d.terms.join('\n'));

  bool get _pricing => d.docType.hasPricing;

  @override
  void initState() {
    super.initState();
    _savedId = widget.savedId;
  }

  @override
  void dispose() {
    for (final c in [
      _docNumber, _poRef, _subtitle, _clientCompany, _clientName,
      _clientAddress, _clientPhone, _project, _globalDisc, _tax, _dp,
      _pelunasan, _terms,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _money(String s) =>
      double.tryParse(s.replaceAll('.', '').replaceAll(',', '.')) ?? 0;
  double _pct(String s) => double.tryParse(s.replaceAll(',', '.')) ?? 0;

  void _sync() {
    d.docNumber = _docNumber.text.trim();
    d.poRef = _poRef.text.trim();
    d.docSubtitle = _subtitle.text.trim();
    d.clientCompany = _clientCompany.text.trim();
    d.clientName = _clientName.text.trim();
    d.clientAddress = _clientAddress.text.trim();
    d.clientPhone = _clientPhone.text.trim();
    d.projectName = _project.text.trim();
    d.globalDiscount = _money(_globalDisc.text);
    d.taxRate = _pct(_tax.text);
    d.dpPercent = _pct(_dp.text);
    d.pelunasanPercent = _pct(_pelunasan.text);
    d.terms = _terms.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _addItem() async {
    final item = await showItemEditor(context, showPricing: _pricing);
    if (item != null) setState(() => d.items.add(item));
  }

  Future<void> _editItem(int i) async {
    final item =
        await showItemEditor(context, existing: d.items[i], showPricing: _pricing);
    if (item != null) setState(() => d.items[i] = item);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: d.date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => d.dateMillis = picked.millisecondsSinceEpoch);
    }
  }

  Future<void> _save() async {
    _sync();
    _savedId ??= 'doc_${DateTime.now().millisecondsSinceEpoch}';
    await _storage.saveDocument(SavedDocument(
      id: _savedId!,
      data: d,
      savedAtMillis: DateTime.now().millisecondsSinceEpoch,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dokumen tersimpan')),
    );
  }

  Future<void> _preview() async {
    _sync();
    if (d.items.where((it) => it.name.trim().isNotEmpty).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal satu barang')),
      );
      return;
    }
    // simpan otomatis lalu buka preview
    await _save();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PreviewScreen(profile: widget.profile, document: d),
      ),
    );
    setState(() {}); // refresh posisi ttd/stempel bila berubah
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Buat ${d.docType.label}'),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            tooltip: 'Simpan',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          _headerSection(),
          _clientSection(),
          _itemsSection(),
          if (_pricing) _pricingSection(),
          if (_pricing) _termsSection(),
          _signatureSection(),
        ],
      ),
      bottomNavigationBar: _bottomBar(),
    );
  }

  // ---------------- sections ----------------
  Widget _card(String title, IconData icon, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: AppColors.brand, size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
            ]),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _headerSection() {
    return _card('Informasi Dokumen', Icons.description, [
      _field(_docNumber, 'Nomor Dokumen'),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Tanggal'),
        subtitle: Text(tanggalIndo(d.date)),
        trailing: const Icon(Icons.calendar_today, size: 20),
        onTap: _pickDate,
      ),
      _field(_poRef, 'PO Ref (opsional)'),
      if (_pricing) _field(_subtitle, 'Subjudul (opsional)'),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Judul di samping kop'),
        subtitle: const Text('Nonaktif = judul di bawah kop'),
        value: d.titleInHeader,
        activeColor: AppColors.brand,
        onChanged: (v) => setState(() => d.titleInHeader = v),
      ),
    ]);
  }

  Widget _clientSection() {
    return _card('Data Klien', Icons.person, [
      _field(_clientCompany, 'Nama Perusahaan Klien (opsional)'),
      _field(_clientName, 'Nama Kontak (UP)'),
      _field(_clientAddress, 'Alamat Klien', maxLines: 2),
      _field(_clientPhone, 'Telepon Klien', keyboard: TextInputType.phone),
      _field(_project, 'Nama Proyek (opsional)'),
    ]);
  }

  Widget _itemsSection() {
    return _card('Daftar Barang', Icons.inventory_2, [
      if (d.items.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Belum ada barang.',
              style: TextStyle(color: Colors.black54)),
        ),
      ...List.generate(d.items.length, (i) {
        final it = d.items[i];
        return Dismissible(
          key: ValueKey('item_${i}_${it.name}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            color: Colors.red.shade400,
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) => setState(() => d.items.removeAt(i)),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${i + 1}. ${it.name}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(_pricing
                ? '${angka(it.quantity)} ${it.unit} × Rp ${rupiah(it.price)}'
                    '${it.discount > 0 ? '  (−${angka(it.discount)}%)' : ''}'
                : '${angka(it.quantity)} ${it.unit}'),
            trailing: _pricing
                ? Text('Rp ${rupiah(it.lineTotal)}',
                    style: const TextStyle(fontWeight: FontWeight.w700))
                : null,
            onTap: () => _editItem(i),
          ),
        );
      }),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
        style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.brand,
            side: const BorderSide(color: AppColors.brand)),
      ),
      if (_pricing && d.items.isNotEmpty) ...[
        const Divider(height: 24),
        _totalRow('Subtotal', d.subtotal, bold: true),
      ],
    ]);
  }

  Widget _pricingSection() {
    return _card('Ringkasan Biaya', Icons.calculate, [
      _field(_globalDisc, 'Diskon Global (Rp)',
          keyboard: TextInputType.number,
          onChanged: (v) => setState(() => d.globalDiscount = _money(v))),
      _toggleWithField(
        'PPN',
        d.useTax,
        (v) => setState(() => d.useTax = v),
        _tax,
        'Tarif PPN (%)',
        (v) => setState(() => d.taxRate = _pct(v)),
      ),
      _toggleWithField(
        'Uang Muka (DP)',
        d.useDP,
        (v) => setState(() => d.useDP = v),
        _dp,
        'DP (%)',
        (v) => setState(() => d.dpPercent = _pct(v)),
      ),
      _toggleWithField(
        'Pelunasan',
        d.usePelunasan,
        (v) => setState(() => d.usePelunasan = v),
        _pelunasan,
        'Pelunasan (%)',
        (v) => setState(() => d.pelunasanPercent = _pct(v)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Tampilkan Grand Total'),
        value: d.showGrandTotal,
        activeColor: AppColors.brand,
        onChanged: (v) => setState(() => d.showGrandTotal = v),
      ),
      const Divider(height: 20),
      _totalRow('Subtotal', d.subtotal),
      if (d.globalDiscount > 0) _totalRow('Diskon', -d.globalDiscount),
      if (d.useTax) _totalRow('PPN ${angka(d.taxRate)}%', d.taxAmount),
      _totalRow('TOTAL', d.totalAmount, bold: true, highlight: true),
      if (d.useDP) _totalRow('DP ${angka(d.dpPercent)}%', d.dpAmount),
      if (d.useDP && !d.usePelunasan)
        _totalRow('Sisa Pembayaran', d.sisaBayar),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.pale,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('Terbilang: ${_terbilangPreview()}',
            style: const TextStyle(
                fontStyle: FontStyle.italic, fontSize: 12)),
      ),
    ]);
  }

  String _terbilangPreview() {
    // ringkas untuk tampilan editor
    final v = d.totalAmount;
    return v <= 0 ? '-' : '${rupiah(v)} rupiah';
  }

  Widget _termsSection() {
    return _card('Syarat & Ketentuan', Icons.rule, [
      const Text('Satu baris per poin. Kosongkan untuk menyembunyikan.',
          style: TextStyle(fontSize: 12, color: Colors.black54)),
      const SizedBox(height: 8),
      _field(_terms, '', maxLines: 5),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Sertakan Info Bank'),
        value: d.includeBank,
        activeColor: AppColors.brand,
        onChanged: (v) => setState(() => d.includeBank = v),
      ),
    ]);
  }

  Widget _signatureSection() {
    return _card('Tanda Tangan & Stempel', Icons.approval, [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Sertakan Tanda Tangan'),
        subtitle: widget.profile.signatureDataUri == null
            ? const Text('Belum diatur di Pengaturan',
                style: TextStyle(color: Colors.orange))
            : null,
        value: d.includeSignature,
        activeColor: AppColors.brand,
        onChanged: (v) => setState(() => d.includeSignature = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Sertakan Stempel'),
        subtitle: widget.profile.stampDataUri == null
            ? const Text('Belum diatur di Pengaturan',
                style: TextStyle(color: Colors.orange))
            : null,
        value: d.includeStamp,
        activeColor: AppColors.brand,
        onChanged: (v) => setState(() => d.includeStamp = v),
      ),
      const Text(
        'Atur posisi tanda tangan & stempel dengan cara menggeser langsung '
        'pada layar Preview.',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      ),
    ]);
  }

  Widget _bottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_pricing) ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Total',
                        style: TextStyle(fontSize: 11, color: Colors.black54)),
                    Text('Rp ${rupiah(d.totalAmount)}',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brand)),
                  ],
                ),
              ),
            ] else
              const Spacer(),
            FilledButton.icon(
              onPressed: _preview,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Preview & Export'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- helpers ----------------
  Widget _field(TextEditingController c, String label,
      {int maxLines = 1,
      TextInputType? keyboard,
      ValueChanged<String>? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label.isEmpty ? null : label),
      ),
    );
  }

  Widget _toggleWithField(
    String title,
    bool value,
    ValueChanged<bool> onToggle,
    TextEditingController c,
    String fieldLabel,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          value: value,
          activeColor: AppColors.brand,
          onChanged: onToggle,
        ),
        if (value)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: TextField(
              controller: c,
              keyboardType: TextInputType.number,
              onChanged: onChanged,
              decoration: InputDecoration(labelText: fieldLabel),
            ),
          ),
      ],
    );
  }

  Widget _totalRow(String label, double value,
      {bool bold = false, bool highlight = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 15 : 13,
      color: highlight ? AppColors.brand : Colors.black87,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text('${value < 0 ? '− ' : ''}Rp ${rupiah(value.abs())}',
              style: style),
        ],
      ),
    );
  }
}
