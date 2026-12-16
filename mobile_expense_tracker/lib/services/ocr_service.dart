import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';

class OcrReceiptResult {
  final String rawText;
  final String merchantName;
  final String transactionDate;
  final double totalAmount;
  final String suggestedCategoryName;
  final List<TransactionItemModel> items;

  OcrReceiptResult({
    required this.rawText,
    required this.merchantName,
    required this.transactionDate,
    required this.totalAmount,
    required this.suggestedCategoryName,
    required this.items,
  });
}

class OcrService {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrReceiptResult> scanAndParseReceipt(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);

    final String rawText = recognizedText.text;
    final List<String> lines = rawText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    // 1. Ambil Nama Toko dari 3 baris teratas yang bukan angka murni
    String merchantName = 'Toko / Merchant';
    for (var line in lines.take(3)) {
      if (line.length > 2 && !RegExp(r'^[0-9\W]+$').hasMatch(line)) {
        merchantName = line;
        break;
      }
    }

    // 2. Ambil Tanggal Struk
    String transactionDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dateRegex = RegExp(r'(\d{2}[/-]\d{2}[/-]\d{4})|(\d{4}[/-]\d{2}[/-]\d{2})');
    for (var line in lines) {
      final match = dateRegex.firstMatch(line);
      if (match != null) {
        transactionDate = _normalizeDate(match.group(0)!);
        break;
      }
    }

    // 3. Ekstrak Daftar Barang, Harga, dan Total Pembayaran
    double? detectedTotal;
    List<TransactionItemModel> parsedItems = [];
    final priceRegex = RegExp(r'(?:Rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})');

    for (var line in lines) {
      final lower = line.toLowerCase();

      if (lower.contains('total') &&
          !lower.contains('sub') &&
          !lower.contains('item') &&
          !lower.contains('qty')) {
        final matches = priceRegex.allMatches(line).toList();
        if (matches.isNotEmpty) {
          detectedTotal = _parseAmount(matches.last.group(1)!);
        }
        continue;
      }

      if (lower.contains('tunai') ||
          lower.contains('cash') ||
          lower.contains('kembali') ||
          lower.contains('change') ||
          lower.contains('ppn') ||
          lower.contains('diskon')) {
        continue;
      }

      final matches = priceRegex.allMatches(line).toList();
      if (matches.isNotEmpty) {
        final lastMatch = matches.last;
        final price = _parseAmount(lastMatch.group(1)!);
        final itemNamePart = line.substring(0, lastMatch.start).trim();

        if (itemNamePart.length >= 2 && price > 0 && price < 50000000) {
          parsedItems.add(
            TransactionItemModel(
              itemName: itemNamePart.replaceAll(RegExp(r'[\d\s*xX]+$'), '').trim(),
              quantity: 1,
              price: price,
            ),
          );
        }
      }
    }

    if (detectedTotal == null || detectedTotal == 0) {
      if (parsedItems.isNotEmpty) {
        detectedTotal = parsedItems.fold(0.0, (sum, item) => sum! + item.price);
      } else {
        detectedTotal = 0;
      }
    }

    // 4. Kategorisasi Otomatis Berdasarkan Kata Kunci
    final String suggestedCategory = _detectCategory(rawText.toLowerCase());

    return OcrReceiptResult(
      rawText: rawText,
      merchantName: merchantName,
      transactionDate: transactionDate,
      totalAmount: detectedTotal ?? 0,
      suggestedCategoryName: suggestedCategory,
      items: parsedItems,
    );
  }

  double _parseAmount(String rawNumber) {
    String cleaned = rawNumber.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0;
  }

  String _normalizeDate(String rawDate) {
    try {
      String normalized = rawDate.replaceAll('/', '-');
      List<String> parts = normalized.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          return '${parts[0]}-${parts[1].padLeft(2, '0')}-${parts[2].padLeft(2, '0')}';
        } else {
          return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
        }
      }
    } catch (_) {}
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  String _detectCategory(String text) {
    if (text.contains('kopi') ||
        text.contains('cafe') ||
        text.contains('resto') ||
        text.contains('warung') ||
        text.contains('ayam') ||
        text.contains('nasi') ||
        text.contains('mie') ||
        text.contains('teh') ||
        text.contains('roti') ||
        text.contains('mcd') ||
        text.contains('kfc') ||
        text.contains('mixue')) {
      return 'Makanan & Minuman';
    }
    if (text.contains('indomaret') ||
        text.contains('alfamart') ||
        text.contains('supermarket') ||
        text.contains('sabun') ||
        text.contains('shampoo') ||
        text.contains('beras') ||
        text.contains('susu')) {
      return 'Belanja Harian';
    }
    if (text.contains('pertamina') ||
        text.contains('spbu') ||
        text.contains('pertalite') ||
        text.contains('pertamax') ||
        text.contains('grab') ||
        text.contains('gojek') ||
        text.contains('parkir') ||
        text.contains('tol')) {
      return 'Transportasi';
    }
    if (text.contains('pln') ||
        text.contains('listrik') ||
        text.contains('pdam') ||
        text.contains('wifi') ||
        text.contains('pulsa') ||
        text.contains('kuota')) {
      return 'Tagihan & Utilitas';
    }
    if (text.contains('apotek') ||
        text.contains('kimia farma') ||
        text.contains('obat') ||
        text.contains('klinik') ||
        text.contains('rs ') ||
        text.contains('vitamin')) {
      return 'Kesehatan';
    }
    if (text.contains('bioskop') ||
        text.contains('xxi') ||
        text.contains('cgv') ||
        text.contains('tiket') ||
        text.contains('game')) {
      return 'Hiburan';
    }
    return 'Lainnya';
  }

  void dispose() {
    _textRecognizer.close();
  }
}