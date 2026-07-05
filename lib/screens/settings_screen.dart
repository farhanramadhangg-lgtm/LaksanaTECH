import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';

import '../models/company_profile.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/logo_image.dart';

class SettingsScreen extends StatefulWidget {
  final CompanyProfile profile;
  const SettingsScreen({super.key, required this.profile});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();
  late CompanyProfile p;

  late final _name = TextEditingController(text: p.companyName);
  late final _address = TextEditingController(text: p.address);
  late final _email = TextEditingController(text: p.email);
  late final _phone = TextEditingController(text: p.phone);
  late final _bankName = TextEditingController(text: p.bankName);
  late final _bankAccName = TextEditingController(text: p.bankAccountName);
  late final _bankAccNo = TextEditingController(text: p.bankAccountNumber);
  late final _signer = TextEditingController(text: p.signerName);
  late final _signerPos = TextEditingController(text: p.signerPosition);
  late final _upPrefix = TextEditingController(text: p.upPrefix);
  late final _tax = TextEditingController(text: p.taxRate.toString());
  late final _terms =
      TextEditingController(text: p.defaultTerms.join('\n'));

  @override
  void initState() {
    super.initState();
    p = widget.profile;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _address, _email, _phone, _bankName, _bankAccName, _bankAccNo,
      _signer, _signerPos, _upPrefix, _tax, _terms,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    p.companyName = _name.text.trim();
    p.address = _address.text.trim();
    p.email = _email.text.trim();
    p.phone = _phone.text.trim();
    p.bankName = _bankName.text.trim();
    p.bankAccountName = _bankAccName.text.trim();
    p.bankAccountNumber = _bankAccNo.text.trim();
    p.signerName = _signer.text.trim();
    p.signerPosition = _signerPos.text.trim();
    p.upPrefix = _upPrefix.text.trim().isEmpty ? 'Bpk/Ibu' : _upPrefix.text.trim();
    p.taxRate = double.tryParse(_tax.text.replaceAll(',', '.')) ?? 11;
    p.defaultTerms = _terms.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    await _storage.saveProfile(p);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil perusahaan tersimpan')),
    );
    Navigator.pop(context);
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final x =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final ext = x.name.toLowerCase().endsWith('jpg') ||
            x.name.toLowerCase().endsWith('jpeg')
        ? 'jpeg'
        : 'png';
    setState(() {
      p.logoDataUri = 'data:image/$ext;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> _pickImage(bool isSignature) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final ext = x.name.toLowerCase().endsWith('jpg') ||
            x.name.toLowerCase().endsWith('jpeg')
        ? 'jpeg'
        : 'png';
    final uri = 'data:image/$ext;base64,${base64Encode(bytes)}';
    setState(() {
      if (isSignature) {
        p.signatureDataUri = uri;
      } else {
        p.stampDataUri = uri;
      }
    });
  }

  Future<void> _pickColor() async {
    Color temp = Color(p.themeColor);
    final chosen = await showDialog<Color>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Warna Tema Dokumen'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: temp,
            onColorChanged: (c) => temp = c,
            enableAlpha: false,
            pickerAreaHeightPercent: 0.7,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, temp),
              child: const Text('Pilih')),
        ],
      ),
    );
    if (chosen != null) {
      setState(() => p.themeColor = chosen.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Perusahaan'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save, color: Colors.white),
            label: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Identitas Perusahaan', Icons.business, [
            _field(_name, 'Nama Perusahaan'),
            _field(_address, 'Alamat', maxLines: 3),
            _field(_email, 'Email', keyboard: TextInputType.emailAddress),
            _field(_phone, 'Telepon', keyboard: TextInputType.phone),
          ]),
          _section('Logo Perusahaan', Icons.image, [
            _logoRow(),
          ]),
          _section('Tampilan Kop Surat', Icons.description, [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan Kop Surat'),
              value: p.useKop,
              activeColor: AppColors.brand,
              onChanged: (v) => setState(() => p.useKop = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan Logo di Kop'),
              value: p.useLogo,
              activeColor: AppColors.brand,
              onChanged: (v) => setState(() => p.useLogo = v),
            ),
            _alignRow('Posisi Logo', p.logoAlign,
                (v) => setState(() => p.logoAlign = v)),
            _alignRow('Posisi Nama', p.nameAlign,
                (v) => setState(() => p.nameAlign = v)),
            _alignRow('Posisi Info', p.infoAlign,
                (v) => setState(() => p.infoAlign = v)),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Warna Tema Dokumen'),
              trailing: GestureDetector(
                onTap: _pickColor,
                child: Container(
                  width: 40,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Color(p.themeColor),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                ),
              ),
              onTap: _pickColor,
            ),
          ]),
          _section('Gaya Invoice', Icons.receipt_long, [
            const Text(
                'Pilih tampilan PDF untuk Invoice. Gaya Minimalis lebih bersih '
                'dan profesional; warna tema dipakai sebagai aksen halus.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 10),
            for (final s in InvoiceStyle.values)
              RadioListTile<InvoiceStyle>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: AppColors.brand,
                title: Text(s.label),
                value: s,
                groupValue: p.invoiceStyle,
                onChanged: (v) =>
                    setState(() => p.invoiceStyle = v ?? p.invoiceStyle),
              ),
          ]),
          _section('Informasi Bank', Icons.account_balance, [
            _field(_bankName, 'Nama Bank'),
            _field(_bankAccName, 'Atas Nama'),
            _field(_bankAccNo, 'Nomor Rekening',
                keyboard: TextInputType.number),
          ]),
          _section('Penanda Tangan', Icons.draw, [
            _field(_signer, 'Nama Penanda Tangan'),
            _field(_signerPos, 'Jabatan'),
            _field(_upPrefix, 'Awalan UP (mis. Bpk/Ibu)'),
          ]),
          _section('Tanda Tangan & Stempel', Icons.approval, [
            _imageRow('Tanda Tangan', p.signatureDataUri, true),
            const SizedBox(height: 12),
            _imageRow('Stempel / Cap', p.stampDataUri, false),
          ]),
          _section('Default Dokumen', Icons.tune, [
            _field(_tax, 'Tarif PPN default (%)',
                keyboard: TextInputType.number),
            const SizedBox(height: 4),
            const Text('Syarat & Ketentuan default (satu baris per poin):',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 6),
            _field(_terms, '', maxLines: 5),
          ]),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Simpan Profil'),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.brand, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {int maxLines = 1, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label.isEmpty ? null : label),
      ),
    );
  }

  Widget _alignRow(String label, AlignOpt value, ValueChanged<AlignOpt> onChg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label)),
          const Spacer(),
          SegmentedButton<AlignOpt>(
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            segments: const [
              ButtonSegment(value: AlignOpt.left, icon: Icon(Icons.format_align_left)),
              ButtonSegment(value: AlignOpt.center, icon: Icon(Icons.format_align_center)),
              ButtonSegment(value: AlignOpt.right, icon: Icon(Icons.format_align_right)),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChg(s.first),
          ),
        ],
      ),
    );
  }

  Widget _logoRow() {
    final custom = p.logoDataUri != null;
    return Row(
      children: [
        Container(
          width: 74,
          height: 74,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F8F6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: LogoImage(dataUri: p.logoDataUri),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(custom ? 'Logo kustom aktif' : 'Memakai logo bawaan',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              const Text('Tampil di header aplikasi & kop surat dokumen.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickLogo,
                    icon: const Icon(Icons.upload, size: 18),
                    label: Text(custom ? 'Ganti Logo' : 'Unggah Logo'),
                  ),
                  if (custom) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () =>
                          setState(() => p.logoDataUri = null),
                      child: const Text('Reset'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imageRow(String label, String? dataUri, bool isSignature) {
    return Row(
      children: [
        Container(
          width: 90,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFFF6F8F6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          alignment: Alignment.center,
          child: dataUri == null
              ? Icon(Icons.image_outlined, color: Colors.grey.shade400)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(
                    base64Decode(dataUri.split(',').last),
                    fit: BoxFit.contain,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickImage(isSignature),
                    icon: const Icon(Icons.upload, size: 18),
                    label: Text(dataUri == null ? 'Pilih' : 'Ganti'),
                  ),
                  if (dataUri != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() {
                        if (isSignature) {
                          p.signatureDataUri = null;
                        } else {
                          p.stampDataUri = null;
                        }
                      }),
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
