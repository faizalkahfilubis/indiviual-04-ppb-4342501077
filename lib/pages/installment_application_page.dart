import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InstallmentApplicationPage extends StatefulWidget {
  const InstallmentApplicationPage({super.key});

  @override
  State<InstallmentApplicationPage> createState() =>
      _InstallmentApplicationPageState();
}

class _InstallmentApplicationPageState
    extends State<InstallmentApplicationPage> {
  // ---------- [INPUT] FormState, Controller, FocusNode ----------
  final _formKey = GlobalKey<FormState>();
  // Key khusus field DP agar bisa divalidasi ulang dari field Harga (cross-field)
  final _dpFieldKey = GlobalKey<FormFieldState<String>>();

  late final TextEditingController _nikController;
  late final TextEditingController _phoneController;
  late final TextEditingController _priceController;
  late final TextEditingController _dpController;

  late final FocusNode _nikFocus;
  late final FocusNode _phoneFocus;
  late final FocusNode _priceFocus;
  late final FocusNode _dpFocus;

  // ---------- State lokal ----------
  static const List<int> _tenorOptions = [3, 6, 12];
  static const double _monthlyRate = 0.015; // bunga flat 1,5% / bulan
  static const int _minPrice = 1000000;
  int _tenor = 3;

  @override
  void initState() {
    super.initState();
    _nikController = TextEditingController();
    _phoneController = TextEditingController();
    _priceController = TextEditingController();
    _dpController = TextEditingController();

    _nikFocus = FocusNode();
    _phoneFocus = FocusNode();
    _priceFocus = FocusNode();
    _dpFocus = FocusNode();
  }

  @override
  void dispose() {
    // [OUTPUT] Lepas semua resource agar tidak memory leak
    _nikController.dispose();
    _phoneController.dispose();
    _priceController.dispose();
    _dpController.dispose();

    _nikFocus.dispose();
    _phoneFocus.dispose();
    _priceFocus.dispose();
    _dpFocus.dispose();
    super.dispose();
  }

  // ---------- [PROSES] Helper parsing & kalkulasi ----------

  /// Parsing aman: input kosong / tidak valid -> 0 (tidak pernah crash).
  int _parse(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  int get _price => _parse(_priceController.text);
  int get _dp => _parse(_dpController.text);

  /// Pokok pinjaman hanya dihitung jika DP < Harga, selain itu 0.
  int get _principal => (_price > 0 && _dp >= 0 && _dp < _price) ? _price - _dp : 0;
  double get _totalInterest => _principal * _monthlyRate * _tenor;
  double get _monthlyInstallment =>
      _tenor == 0 ? 0 : (_principal + _totalInterest) / _tenor;

  String _rp(num value) {
    final s = value.round().toString();
    final formatted =
        s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
    return 'Rp $formatted';
  }

  // ---------- [PROSES] Validator ----------

  String? _validateNik(String? val) {
    final v = val?.trim() ?? '';
    if (v.isEmpty) return 'NIK wajib diisi';
    if (!RegExp(r'^[0-9]{16}$').hasMatch(v)) {
      return 'NIK harus tepat 16 digit angka (saat ini ${v.length} digit)';
    }
    return null;
  }

  String? _validatePhone(String? val) {
    final v = val?.trim() ?? '';
    if (v.isEmpty) return 'Nomor WhatsApp wajib diisi';
    if (!(v.startsWith('08') || v.startsWith('+628'))) {
      return 'Nomor harus diawali 08 atau +628';
    }
    if (!RegExp(r'^(\+62|0)8[1-9][0-9]{7,10}$').hasMatch(v)) {
      return 'Format nomor seluler tidak sesuai (contoh: 081234567890)';
    }
    return null;
  }

  String? _validatePrice(String? val) {
    final price = _parse(val ?? '');
    if ((val ?? '').trim().isEmpty) return 'Harga barang wajib diisi';
    if (price < _minPrice) return 'Harga minimal ${_rp(_minPrice)}';
    return null;
  }

  String? _validateDp(String? val) {
    if ((val ?? '').trim().isEmpty) return 'Uang muka (DP) wajib diisi';
    final price = _price;
    final dp = _parse(val!);
    if (price < _minPrice) return 'Isi Harga Barang yang valid terlebih dahulu';
    if (dp * 5 < price) {
      return 'DP minimal 20% dari harga (${_rp(price * 0.2)})';
    }
    if (dp >= price) return 'DP harus kurang dari Harga Barang';
    return null;
  }

  // ---------- [PROSES & OUTPUT] Submit ----------

  void _handleSubmit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pengajuan Berhasil'),
          content: Text(
            'NIK: ${_nikController.text.trim()}\n'
            'WhatsApp: ${_phoneController.text.trim()}\n'
            'Harga Barang: ${_rp(_price)}\n'
            'DP: ${_rp(_dp)}\n'
            'Tenor: $_tenor bulan\n'
            'Cicilan/bulan: ${_rp(_monthlyInstallment)}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Tap di luar field menutup keyboard
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengajuan Cicilan Elektronik'),
          backgroundColor: const Color(0xFF02569B),
          foregroundColor: Colors.white,
        ),
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. NIK
                  TextFormField(
                    controller: _nikController,
                    focusNode: _nikFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 150),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_phoneFocus),
                    decoration: const InputDecoration(
                      labelText: 'NIK (16 digit)',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateNik,
                  ),
                  const SizedBox(height: 16),

                  // 2. WhatsApp
                  TextFormField(
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 150),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    ],
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_priceFocus),
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp Aktif',
                      hintText: '08xxxxxxxxxx atau +628xxxxxxxxxx',
                      prefixIcon: Icon(Icons.phone_android),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validatePhone,
                  ),
                  const SizedBox(height: 16),

                  // 3a. Harga Barang
                  TextFormField(
                    controller: _priceController,
                    focusNode: _priceFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 150),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) {
                      // Update kalkulasi + validasi silang DP seketika
                      setState(() {});
                      if (_dpController.text.isNotEmpty) {
                        _dpFieldKey.currentState?.validate();
                      }
                    },
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_dpFocus),
                    decoration: const InputDecoration(
                      labelText: 'Harga Barang (Rp)',
                      prefixIcon: Icon(Icons.sell_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validatePrice,
                  ),
                  const SizedBox(height: 16),

                  // 3b. Uang Muka (DP)
                  TextFormField(
                    key: _dpFieldKey,
                    controller: _dpController,
                    focusNode: _dpFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 200),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).unfocus(),
                    decoration: InputDecoration(
                      labelText: 'Uang Muka / DP (Rp)',
                      helperText: _price >= _minPrice
                          ? 'Minimal ${_rp(_price * 0.2)} (20% dari harga)'
                          : 'Minimal 20% dari Harga Barang',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: _validateDp,
                  ),
                  const SizedBox(height: 20),

                  // 4. Tenor
                  const Text('Tenor Cicilan',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: _tenorOptions.map((t) {
                      return ChoiceChip(
                        label: Text('$t bulan'),
                        selected: _tenor == t,
                        onSelected: (_) {
                          FocusScope.of(context).unfocus();
                          setState(() => _tenor = t);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Panel ringkasan real-time
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      children: [
                        _summaryRow('Pokok Pinjaman', _rp(_principal)),
                        const SizedBox(height: 8),
                        _summaryRow(
                            'Total Bunga (1,5% x $_tenor bln)',
                            _rp(_totalInterest)),
                        const Divider(height: 20),
                        _summaryRow('Cicilan per Bulan',
                            _rp(_monthlyInstallment),
                            bold: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF02569B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _handleSubmit,
                    child: const Text('Ajukan Cicilan',
                        style: TextStyle(fontSize: 15)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label)),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            fontSize: bold ? 17 : 14,
            color: bold ? const Color(0xFF02569B) : null,
          ),
        ),
      ],
    );
  }
}
