import 'package:flutter/material.dart';

import '../models/document.dart';
import '../services/formatters.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

/// Rekap mutasi dokumen: ringkasan jumlah & nilai per bulan atau per tahun.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _storage = StorageService();
  List<SavedDocument> _docs = [];
  bool _loading = true;

  bool _monthly = true; // true = per bulan, false = per tahun
  DocType? _filter; // null = semua jenis
  int _year = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final docs = await _storage.loadDocuments();
    if (!mounted) return;
    setState(() {
      _docs = docs;
      _loading = false;
      final years = _yearsOf(docs);
      if (!years.contains(_year)) _year = years.last;
    });
  }

  List<int> _yearsOf(List<SavedDocument> docs) {
    final ys = docs.map((s) => s.data.date.year).toSet().toList()..sort();
    return ys.isEmpty ? [DateTime.now().year] : ys;
  }

  List<SavedDocument> get _filtered => _docs
      .where((s) => _filter == null || s.data.docType == _filter)
      .toList();

  double _totalOf(Iterable<SavedDocument> docs) => docs
      .where((s) => s.data.docType.hasPricing)
      .fold(0.0, (t, s) => t + s.data.totalAmount);

  String _breakdown(Iterable<SavedDocument> docs) {
    final parts = <String>[];
    for (final t in DocType.values) {
      final n = docs.where((s) => s.data.docType == t).length;
      if (n > 0) parts.add('$n ${t.label}');
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final years = _yearsOf(_docs);
    final scope = _monthly
        ? _filtered.where((s) => s.data.date.year == _year).toList()
        : _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Rekap Mutasi')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _modeAndFilter(years),
                  const SizedBox(height: 14),
                  _summaryCard(scope),
                  const SizedBox(height: 18),
                  if (_docs.isEmpty)
                    _empty()
                  else if (_monthly)
                    ..._monthRows(scope)
                  else
                    ..._yearRows(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _modeAndFilter(List<int> years) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: SegmentedButton<bool>(
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  selectedBackgroundColor: AppColors.brand,
                  selectedForegroundColor: Colors.white,
                ),
                segments: const [
                  ButtonSegment(
                      value: true,
                      icon: Icon(Icons.calendar_view_month, size: 18),
                      label: Text('Per Bulan')),
                  ButtonSegment(
                      value: false,
                      icon: Icon(Icons.calendar_today, size: 18),
                      label: Text('Per Tahun')),
                ],
                selected: {_monthly},
                onSelectionChanged: (s) =>
                    setState(() => _monthly = s.first),
              ),
            ),
            if (_monthly) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDDE4DD)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _year,
                    items: [
                      for (final y in years.reversed)
                        DropdownMenuItem(value: y, child: Text('$y')),
                    ],
                    onChanged: (y) =>
                        setState(() => _year = y ?? _year),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(null, 'Semua'),
              for (final t in DocType.values) _chip(t, t.label),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(DocType? t, String label) {
    final selected = _filter == t;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.brand,
        labelStyle: TextStyle(
            color: selected ? Colors.white : Colors.black87, fontSize: 13),
        onSelected: (_) => setState(() => _filter = t),
      ),
    );
  }

  Widget _summaryCard(List<SavedDocument> scope) {
    final title = _monthly ? 'Ringkasan $_year' : 'Ringkasan Semua Tahun';
    final total = _totalOf(scope);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                    'Total Dokumen', '${scope.length}',
                    icon: Icons.description_outlined),
              ),
              Expanded(
                child: _summaryItem('Total Nilai', 'Rp ${rupiah(total)}',
                    icon: Icons.payments_outlined),
              ),
            ],
          ),
          if (scope.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_breakdown(scope),
                style:
                    const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, {required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  List<Widget> _monthRows(List<SavedDocument> scope) {
    return [
      for (var m = 12; m >= 1; m--)
        _periodTile(
          label: namaBulan(m),
          docs: scope.where((s) => s.data.date.month == m).toList(),
        ),
    ];
  }

  List<Widget> _yearRows() {
    final years = _yearsOf(_filtered).reversed;
    return [
      for (final y in years)
        _periodTile(
          label: '$y',
          docs: _filtered.where((s) => s.data.date.year == y).toList(),
        ),
    ];
  }

  Widget _periodTile(
      {required String label, required List<SavedDocument> docs}) {
    final total = _totalOf(docs);
    final empty = docs.isEmpty;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: empty
          ? ListTile(
              dense: true,
              title: Text(label,
                  style: TextStyle(
                      color: Colors.grey.shade400,
                      fontWeight: FontWeight.w500)),
              trailing: Text('-',
                  style: TextStyle(color: Colors.grey.shade400)),
            )
          : ExpansionTile(
              shape: const Border(),
              title: Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: Text(_breakdown(docs),
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Rp ${rupiah(total)}',
                      style: const TextStyle(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                  Text('${docs.length} dokumen',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
              children: [for (final s in docs) _docRow(s)],
            ),
    );
  }

  Widget _docRow(SavedDocument s) {
    final d = s.data;
    final icon = switch (d.docType) {
      DocType.invoice => Icons.receipt_long,
      DocType.quote => Icons.request_quote,
      DocType.delivery => Icons.local_shipping,
    };
    final client = d.clientCompany.isNotEmpty
        ? d.clientCompany
        : (d.clientName.isNotEmpty ? d.clientName : 'Tanpa klien');
    return ListTile(
      dense: true,
      leading: Icon(icon, color: AppColors.brand, size: 20),
      title: Text(
        '${d.docType.label} • ${d.docNumber.isEmpty ? '-' : d.docNumber}',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text('$client • ${tanggalIndo(d.date)}',
          style: const TextStyle(fontSize: 12)),
      trailing: d.docType.hasPricing
          ? Text('Rp ${rupiah(d.totalAmount)}',
              style: const TextStyle(fontSize: 12.5))
          : null,
    );
  }

  Widget _empty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1EAE1)),
      ),
      child: Column(
        children: [
          Icon(Icons.insights, size: 42, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text('Belum ada dokumen untuk direkap',
              style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 2),
          Text('Rekap terisi otomatis dari dokumen yang kamu buat.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        ],
      ),
    );
  }
}
