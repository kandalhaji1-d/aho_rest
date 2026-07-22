import 'dart:io';
import 'package:intl/intl.dart';

import 'package:esc_pos_utils/esc_pos_utils.dart' as esc;
import 'printer_config.dart';

class PrinterService {

  static String formatIQD(double amount) {
  return NumberFormat('#,###', 'en_US').format(amount);
}
  // =========================
  // TEST PRINTER
  // =========================

  static Future<void> testPrint() async {
    final socket = await Socket.connect(
      PrinterConfig.cashierIp,
      PrinterConfig.cashierPort,
      timeout: const Duration(seconds: 5),
    );

    final profile = await esc.CapabilityProfile.load(name: 'XP-N160I');

    final generator = esc.Generator(esc.PaperSize.mm80, profile);

    List<int> bytes = [];

    bytes += generator.text(
      'Burj Ankawa',
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
        width: esc.PosTextSize.size2,
      ),
    );

    bytes += generator.hr();

    bytes += generator.text(
      'Printer Connected Successfully',
      styles: const esc.PosStyles(align: esc.PosAlign.center),
    );

    bytes += generator.feed(3);

    bytes += generator.cut();

    socket.add(bytes);

    await socket.flush();

    await socket.close();
  }

  // =========================
  // ORDER RECEIPT
  // =========================

  static Future<void> printReceipt({
    required String tableName,
    required List<Map<String, dynamic>> items,
    required double total,
  }) async {
    final socket = await Socket.connect(
      PrinterConfig.cashierIp,
      PrinterConfig.cashierPort,
      timeout: const Duration(seconds: 5),
    );

    final profile = await esc.CapabilityProfile.load(name: 'XP-N160I');

    final generator = esc.Generator(esc.PaperSize.mm80, profile);

    List<int> bytes = [];

    // Header
    bytes += generator.text(
      'Burj Ankawa',
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
        width: esc.PosTextSize.size2,
      ),
    );

    bytes += generator.hr();

    bytes += generator.text(
      'Time : ${DateTime.now().toString().substring(11, 16)}',
      styles: const esc.PosStyles(align: esc.PosAlign.center),
    );

    bytes += generator.text(
      'Order Number: ${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      styles: const esc.PosStyles(align: esc.PosAlign.center),
    );

    bytes += generator.hr();

    bytes += generator.hr();

    final table = tableName.replaceAll('Table ', '');

    bytes += generator.text(
      'Table : $table',
      styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true),
    );

    bytes += generator.hr();

    // ITEMS
    int index = 1;

    for (final item in items) {
      print(item);

      final name = item['name'];
      final qty = item['count'];

      String category = '';

      switch (item['category']) {
        case 'Food':
          category = 'Food';
          break;

        case 'Drinks':
          category = 'Drinks';
          break;

        case 'Shisha':
          category = 'Shisha';
          break;

        default:
          category = item['category']?.toString() ?? '';
      }

      bytes += generator.text(
        '$index- $name ×$qty    [$category]',
        styles: const esc.PosStyles(bold: true),
      );

      index++;
    }

    bytes += generator.hr();

    bytes += generator.text(
      'Total : ${formatIQD(total)} IQD',
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
        width: esc.PosTextSize.size2,
      ),
    );

    bytes += generator.hr();

    bytes += generator.text(
      'Items : ${items.length}',
      styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true),
    );

    bytes += generator.feed(2);

    bytes += generator.cut();

    socket.add(bytes);

    await socket.flush();

    await socket.close();
  }

  static Future<void> printKitchenOrder({
    required String tableName,
    required List<Map<String, dynamic>> items,
  }) async {
    final kitchenItems = items
        .where((item) => item['category'] != 'Shisha')
        .toList();

    if (kitchenItems.isEmpty) {
      return;
    }

    final socket = await Socket.connect(
      PrinterConfig.kitchenIp,
      PrinterConfig.kitchenPort,
      timeout: const Duration(seconds: 5),
    );

    final profile = await esc.CapabilityProfile.load(name: 'XP-N160I');

    final generator = esc.Generator(esc.PaperSize.mm80, profile);

    List<int> bytes = [];

    bytes += generator.text(
      'KITCHEN ORDER',
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
      ),
    );

    bytes += generator.hr();

    bytes += generator.text(
      tableName,
      styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true),
    );

    bytes += generator.hr();

    int index = 1;

    for (final item in kitchenItems) {
      String category = item['category']?.toString() ?? '';

      bytes += generator.text(
        '$index- ${item['name']}  x${item['count']}   [$category]',
        styles: const esc.PosStyles(bold: true),
      );

      index++;
    }

    bytes += generator.feed(3);
    bytes += generator.cut();

    socket.add(bytes);

    await socket.flush();

    await socket.close();
  }
  // =========================
  // HOOKAH ORDER
  // =========================

  static Future<void> printHookahOrder({
    required String tableName,
    required List<Map<String, dynamic>> items,
  }) async {
    final shishaItems = items
        .where((item) => item['category'] == 'Shisha')
        .toList();

    if (shishaItems.isEmpty) {
      return;
    }

    final socket = await Socket.connect(
      PrinterConfig.hookahIp,
      PrinterConfig.hookahPort,
      timeout: const Duration(seconds: 5),
    );

    final profile = await esc.CapabilityProfile.load(name: 'XP-N160I');

    final generator = esc.Generator(esc.PaperSize.mm80, profile);

    List<int> bytes = [];

    bytes += generator.text(
      'HOOKAH ORDER',
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
      ),
    );

    bytes += generator.hr();

    bytes += generator.text(
      tableName,
      styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true),
    );

    bytes += generator.hr();

    int index = 1;

    for (final item in shishaItems) {
      bytes += generator.text(
        '$index- ${item['name']}  x${item['count']}',
        styles: const esc.PosStyles(bold: true),
      );

      index++;
    }

    bytes += generator.feed(3);

    bytes += generator.cut();

    socket.add(bytes);

    await socket.flush();

    await socket.close();
  }
}
