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

  static const Map<String, int> _months = {
    'jan': 1, 'january': 1, 'januari': 1,
    'feb': 2, 'february': 2, 'februari': 2,
    'mar': 3, 'march': 3, 'maret': 3,
    'apr': 4, 'april': 4,
    'may': 5, 'mei': 5,
    'jun': 6, 'june': 6, 'juni': 6,
    'jul': 7, 'july': 7, 'juli': 7,
    'aug': 8, 'august': 8, 'agu': 8, 'agustus': 8,
    'sep': 9, 'sept': 9, 'september': 9,
    'oct': 10, 'october': 10, 'okt': 10, 'oktober': 10,
    'nov': 11, 'november': 11,
    'dec': 12, 'december': 12, 'des': 12, 'desember': 12,
  };

  static final RegExp _priceTokenRegex =
      RegExp(r'^(?:Rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{3,6})$');

  static final RegExp _inlinePriceRegex =
      RegExp(r'(?:Rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})');

  bool _isNoiseLine(String line) {
    final lower = line.toLowerCase().trim();
    if (lower.isEmpty) return true;
    if (RegExp(r'^[-=*_~+.#/\\\s]{2,}$').hasMatch(lower)) return true;
    if (RegExp(
      r'\b(check\s*no|subtotal|sub\s*total|total|payment|pay|debit|kredit|credit|cash|tunai|change|kembali|closed|losed|thank\s*you|come\s*again|kasir|cashier|npwp|struk|receipt|bill|table|meja|pax|ppn|tax|diskon|disc|pos\d*)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return true;
    }
    if (RegExp(r'(https?://|www\.)', caseSensitive: false).hasMatch(lower)) {
      return true;
    }
    if (RegExp(r'^\(?\d{2,4}\)?[-\s.]?\d{3,4}[-\s.]?\d{3,}$').hasMatch(lower)) {
      return true;
    }
    if (RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b').hasMatch(lower)) {
      return true;
    }
    return false;
  }

  Future<OcrReceiptResult> scanAndParseReceipt(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);

    final String rawText = recognizedText.text;
    final List<String> lines = rawText
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final String merchantName = _extractMerchantName(lines);
    final String transactionDate = _extractTransactionDate(rawText);

    // 1. Cari Total (cek baris "Total:" dan angka terdekat setelahnya, atau angka yang berulang di bagian bawah)
    final double totalAmount = _extractTotalAmount(lines);

    // 2. Ekstrak item: dukung 1 baris (nama + harga) maupun 2 blok terpisah (daftar nama item lalu daftar harga item)
    final List<TransactionItemModel> parsedItems =
        _extractItems(lines, totalAmount);

    final String suggestedCategory = _detectCategory(
      '${rawText.toLowerCase()} ${merchantName.toLowerCase()}',
    );

    return OcrReceiptResult(
      rawText: rawText,
      merchantName: merchantName,
      transactionDate: transactionDate,
      totalAmount: totalAmount,
      suggestedCategoryName: suggestedCategory,
      items: parsedItems,
    );
  }

  String _extractMerchantName(List<String> lines) {
    final addressOrPosRegex = RegExp(
      r'\b(jl\.?|jalan|ruko|puko|kav\.?|blok|rt|rw|kec\.?|kab\.?|kota|pos\d*|check\s*no|telp|tlp|fax|closed|losed)\b',
      caseSensitive: false,
    );

    for (final line in lines.take(8)) {
      final letters = RegExp(r'[A-Za-z]').allMatches(line).length;
      final digits = RegExp(r'\d').allMatches(line).length;

      if (letters >= 4 &&
          letters > digits &&
          !addressOrPosRegex.hasMatch(line) &&
          !_isNoiseLine(line)) {
        return line.replaceAll(RegExp(r'[®™*]'), '').trim();
      }
    }

    return 'Toko / Merchant';
  }

  String _extractTransactionDate(String rawText) {
    final numericMatch =
        RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b').firstMatch(rawText);
    if (numericMatch != null) {
      final int p1 = int.parse(numericMatch.group(1)!);
      final int p2 = int.parse(numericMatch.group(2)!);
      int year = int.parse(numericMatch.group(3)!);
      if (year < 100) year += 2000;

      int day = p1;
      int month = p2;
      if (p2 > 12 && p1 <= 12) {
        month = p1;
        day = p2;
      }

      if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return DateFormat('yyyy-MM-dd').format(DateTime(year, month, day));
      }
    }

    final monthKeys = _months.keys.join('|');
    final textDateMatch = RegExp(
      r'\b(\d{1,2})\s+(' + monthKeys + r')[a-z]*\s+(\d{2,4})\b',
      caseSensitive: false,
    ).firstMatch(rawText);

    if (textDateMatch != null) {
      final int day = int.parse(textDateMatch.group(1)!);
      final int? month = _months[textDateMatch.group(2)!.toLowerCase()];
      int year = int.parse(textDateMatch.group(3)!);
      if (year < 100) year += 2000;

      if (month != null && day >= 1 && day <= 31) {
        return DateFormat('yyyy-MM-dd').format(DateTime(year, month, day));
      }
    }

    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  double _extractTotalAmount(List<String> lines) {
    // Cari baris yang memuat "total" (bukan subtotal)
    for (int i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      if (lower.contains('total') &&
          !lower.contains('sub') &&
          !lower.contains('item') &&
          !lower.contains('qty')) {
        // Cek apakah nominal ada di baris yang sama
        final inlineMatches = _inlinePriceRegex.allMatches(lines[i]).toList();
        if (inlineMatches.isNotEmpty) {
          final val = _parseAmount(inlineMatches.last.group(1)!);
          if (val >= 500 && val < 100000000) return val;
        }

        // Jika tidak ada di baris yang sama, cari angka nominal dalam 6 baris berikutnya
        for (int j = i + 1; j < lines.length && j <= i + 6; j++) {
          final candidate = lines[j].trim();
          if (_priceTokenRegex.hasMatch(candidate)) {
            final val = _parseAmount(candidate);
            if (val >= 500 && val < 100000000) return val;
          }
        }
      }
    }

    // Fallback: cari nominal yang muncul berulang (sering terjadi pada Subtotal/Total/Payment)
    final Map<double, int> freq = {};
    for (final line in lines) {
      if (_priceTokenRegex.hasMatch(line.trim())) {
        final val = _parseAmount(line.trim());
        if (val >= 1000 && val < 100000000) {
          freq[val] = (freq[val] ?? 0) + 1;
        }
      }
    }
    for (final entry in freq.entries) {
      if (entry.value >= 2) {
        return entry.key;
      }
    }

    return 0;
  }

  List<TransactionItemModel> _extractItems(List<String> lines, double totalAmount) {
    final List<TransactionItemModel> items = [];
    final List<String> candidateNames = [];
    final List<double> candidatePrices = [];

    for (final line in lines) {
      final trimmed = line.trim();

      // Cek apakah baris ini murni harga/nominal (misal: "11,500", "14,000", "7500")
      if (_priceTokenRegex.hasMatch(trimmed)) {
        final price = _parseAmount(trimmed);
        // Abaikan angka total pembayaran jika sudah terdeteksi
        if (price >= 500 && price < 50000000 && price != totalAmount) {
          candidatePrices.add(price);
        }
        continue;
      }

      if (_isNoiseLine(trimmed)) continue;

      // Cek apakah nama dan harga berada dalam 1 baris yang sama
      final matches = _inlinePriceRegex.allMatches(trimmed).toList();
      if (matches.isNotEmpty) {
        final lastMatch = matches.last;
        final price = _parseAmount(lastMatch.group(1)!);
        String namePart = trimmed.substring(0, lastMatch.start).trim();
        int qty = 1;

        final qtyMatch = RegExp(r'^(\d{1,2})\s*[xX*]?\s+(.+)$').firstMatch(namePart);
        if (qtyMatch != null) {
          qty = int.tryParse(qtyMatch.group(1)!) ?? 1;
          namePart = qtyMatch.group(2)!.trim();
        }

        if (RegExp(r'[A-Za-z]{2,}').hasMatch(namePart) &&
            namePart.length >= 2 &&
            price >= 500 &&
            price < 50000000) {
          items.add(
            TransactionItemModel(
              itemName: namePart,
              quantity: qty > 0 ? qty : 1,
              price: price,
            ),
          );
          continue;
        }
      }

      // Jika bukan baris harga, cek apakah terlihat seperti nama barang (misal "1 Bread Butter Pudding")
      final itemNameMatch =
          RegExp(r'^(?:(\d{1,2})\s+)?([A-Za-z][A-Za-z\s&/.-]{2,})$')
              .firstMatch(trimmed);
      if (itemNameMatch != null) {
        final nameClean = itemNameMatch.group(2)!.trim();
        // Hindari baris header/footer kalimat panjang
        final wordCount = nameClean.split(RegExp(r'\s+')).length;
        if (wordCount <= 5) {
          candidateNames.add(trimmed);
        }
      }
    }

    if (items.isNotEmpty) return items;

    // Pasangkan nama item dengan harga item jika terpisah baris
    final int pairCount = candidateNames.length < candidatePrices.length
        ? candidateNames.length
        : candidatePrices.length;

    for (int i = 0; i < pairCount; i++) {
      String rawName = candidateNames[i];
      int qty = 1;
      final qtyMatch = RegExp(r'^(\d{1,2})\s*[xX*]?\s+(.+)$').firstMatch(rawName);
      if (qtyMatch != null) {
        qty = int.tryParse(qtyMatch.group(1)!) ?? 1;
        rawName = qtyMatch.group(2)!.trim();
      }

      items.add(
        TransactionItemModel(
          itemName: rawName,
          quantity: qty > 0 ? qty : 1,
          price: candidatePrices[i],
        ),
      );
    }

    return items;
  }

  double _parseAmount(String rawNumber) {
    String cleaned = rawNumber.replaceAll(RegExp(r'[^\d,.]'), '').trim();
    if (cleaned.isEmpty) return 0;

    if (cleaned.contains(',') && cleaned.contains('.')) {
      final lastComma = cleaned.lastIndexOf(',');
      final lastDot = cleaned.lastIndexOf('.');
      if (lastComma > lastDot) {
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (cleaned.contains(',')) {
      final parts = cleaned.split(',');
      if (parts.length == 2 && parts[1].length == 3) {
        cleaned = cleaned.replaceAll(',', '');
      } else {
        cleaned = cleaned.replaceAll(',', '.');
      }
    } else if (cleaned.contains('.')) {
      final parts = cleaned.split('.');
      if (parts.length == 2 && parts[1].length == 3) {
        cleaned = cleaned.replaceAll('.', '');
      }
    }

    return double.tryParse(cleaned) ?? 0;
  }

  String _detectCategory(String text) {
    if (text.contains('breadtalk') ||
        text.contains('croissant') ||
        text.contains('pudding') ||
        text.contains('cake') ||
        text.contains('kopi') ||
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
