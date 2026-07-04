import 'package:flutter/material.dart';
import '../models/document.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';

/// Bottom sheet untuk menamb/mengubah satu baris barang.
/// [showPricing] = false untuk Surat Jalan (sembunyikan harga & diskon).
Future<Item?> showItemEditor(
  BuildContext context, {
  Item? existing,
  bool showPricing = true,
}) {
  return showModalBottomSheet<Item>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ItemEditor(existing: existing, showPricing: showPricing),
  );
}

class _ItemEditor extends StatefulWidget {
  final Item? existing;
  final bool showPricing;
  const _ItemEditor({this.existing, required this.showPricing});

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late final _desc =
      TextEditingController(text: widget.existing?.description ?? '');
  late final _qty = TextEditingController(
      text: angka(widget.existing?.quantity ?? 1));
  late final _unit =
      TextEditingController(text: widget.existing?.unit ?? 'pcs');
  late final _price = TextEditingController(
      text: widget.existing == null ? '' : angka(widget.existing!.price));
  late final _disc = TextEditingController(
      text: angka(widget.existing?.discount ?? 0));

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll('.', '').replaceAll(',', '.')) ?? 0;

  void _submit() {
    final item = Item(
      name: _name.text.trim(),
      description: _desc.text.trim(),
      quantity: _num(_qty),
      unit: _unit.text.trim().isEmpty ? 'pcs' : _unit.text.trim(),
      price: widget.showPricing ? _num(_price) : 0,
      discount: widget.showPricing ? _num(_disc) : 0,
    );
    if (item.name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama barang wajib diisi')),
      );
      return;
    }
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Text(widget.existing == null ? 'Tambah Barang' : 'Ubah Barang',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          _f(_name, 'Nama Barang / Jasa'),
          _f(_desc, 'Deskripsi (opsional)', maxLines: 2),
          Row(
            children: [
              Expanded(
                  child: _f(_qty, 'Qty',
                      keyboard: const TextInputType.numberWithOptions(
                          decimal: true))),
              const SizedBox(width: 10),
              Expanded(child: _f(_unit, 'Satuan')),
            ],
          ),
          if (widget.showPricing)
            Row(
              children: [
                Expanded(
                    flex: 3,
                    child: _f(_price, 'Harga Satuan (Rp)',
                        keyboard: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(
                    flex: 2,
                    child: _f(_disc, 'Diskon (%)',
                        keyboard: TextInputType.number)),
              ],
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check),
              label: const Text('Simpan Barang'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _f(TextEditingController c, String label,
      {int maxLines = 1, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          focusColor: AppColors.brand,
        ),
      ),
    );
  }
}
