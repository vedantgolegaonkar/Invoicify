import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../features/invoices/domain/invoice_model.dart';
import '../features/customers/domain/customer_model.dart';

enum ExportDateFilter {
  today,
  thisMonth,
  last30Days,
  thisFinancialYear,
  allTime,
  custom,
}

class ExcelExportService {
  ExcelExportService._();

  static (DateTime?, DateTime?) getDateRangeForFilter(
    ExportDateFilter filter, {
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final now = DateTime.now();

    switch (filter) {
      case ExportDateFilter.today:
        final start = DateTime(now.year, now.month, now.day);
        final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
        return (start, end);

      case ExportDateFilter.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        final nextMonth = now.month == 12 ? DateTime(now.year + 1, 1, 1) : DateTime(now.year, now.month + 1, 1);
        final end = nextMonth.subtract(const Duration(milliseconds: 1));
        return (start, end);

      case ExportDateFilter.last30Days:
        final start = now.subtract(const Duration(days: 30));
        return (start, now);

      case ExportDateFilter.thisFinancialYear:
        // Indian Financial Year runs from April 1 to March 31
        final fyStartYear = now.month >= 4 ? now.year : now.year - 1;
        final start = DateTime(fyStartYear, 4, 1);
        final end = DateTime(fyStartYear + 1, 3, 31, 23, 59, 59, 999);
        return (start, end);

      case ExportDateFilter.allTime:
        return (null, null);

      case ExportDateFilter.custom:
        return (customStart, customEnd);
    }
  }

  static String getFilterTitle(
    ExportDateFilter filter, {
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    switch (filter) {
      case ExportDateFilter.today:
        return 'Today';
      case ExportDateFilter.thisMonth:
        return 'This Month';
      case ExportDateFilter.last30Days:
        return 'Last 30 Days';
      case ExportDateFilter.thisFinancialYear:
        return 'This Financial Year';
      case ExportDateFilter.allTime:
        return 'All Time';
      case ExportDateFilter.custom:
        if (customStart != null && customEnd != null) {
          final fmt = DateFormat('dd MMM yyyy');
          return '${fmt.format(customStart)} to ${fmt.format(customEnd)}';
        }
        return 'Custom Range';
    }
  }

  /// Generates the Excel file bytes for the given filter, invoices, and customers.
  static Uint8List? generateExcelBytes({
    required List<InvoiceModel> invoices,
    required List<CustomerModel> customers,
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final (startDate, endDate) = getDateRangeForFilter(
      filter,
      customStart: customStart,
      customEnd: customEnd,
    );

    // Filter active (non-deleted) invoices
    final activeInvoices = invoices.where((inv) {
      if (inv.isDeleted) return false;
      final date = inv.invoiceDate;
      if (startDate != null && date.isBefore(startDate)) return false;
      if (endDate != null && date.isAfter(endDate)) return false;
      return true;
    }).toList();

    // Sort chronologically ascending
    activeInvoices.sort((a, b) => a.invoiceDate.compareTo(b.invoiceDate));

    if (activeInvoices.isEmpty) {
      return null; // No records to export
    }

    // Customer map for fast lookup
    final customerMap = {for (final c in customers) c.id: c};

    // Create Excel document
    final excel = Excel.createExcel();
    const sheetName = 'Sales & Purchase Register';
    final Sheet sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);

    // Remove any default sheets that are not our sheet
    for (final name in excel.tables.keys.toList()) {
      if (name != sheetName) {
        excel.delete(name);
      }
    }

    // Header styling
    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#1E293B'), // Slate 800 dark navy
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      topBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#CBD5E1')),
      bottomBorder: Border(borderStyle: BorderStyle.Medium, borderColorHex: ExcelColor.fromHexString('#94A3B8')),
      leftBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#CBD5E1')),
      rightBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#CBD5E1')),
    );

    // Data row styling
    final dataStyle = CellStyle(
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Left,
      topBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      bottomBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      leftBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      rightBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
    );

    final numericStyle = CellStyle(
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Right,
      topBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      bottomBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      leftBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
      rightBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: ExcelColor.fromHexString('#E2E8F0')),
    );

    // Headers list (Explicitly excluding Customer State)
    final headers = [
      'Date',
      'Invoice #',
      'Status',
      'Customer Name',
      'Business Name',
      'Customer Mobile',
      'Customer GSTIN',
      'Product / Item',
      'HSN Code',
      'Qty',
      'Unit',
      'Rate (₹)',
      'Subtotal (₹)',
      'GST Amount (₹)',
      'Line Total (₹)',
      'Invoice Grand Total (₹)',
    ];

    // Append Header Row
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    final headerRowIndex = sheet.maxRows - 1;
    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: headerRowIndex));
      cell.cellStyle = headerStyle;
    }

    final dateFormat = DateFormat('dd-MM-yyyy');

    // Populate rows line by line
    for (final invoice in activeInvoices) {
      final customer = customerMap[invoice.customerId];
      final dateStr = dateFormat.format(invoice.invoiceDate);
      final invoiceNum = invoice.invoiceNumber;
      final statusStr = invoice.status.name;
      final customerName = customer?.name ?? 'Unknown Customer';
      final customerBusiness = customer?.businessName ?? '';
      final customerMobile = customer?.mobile ?? '';
      final customerGst = customer?.gstNumber ?? '';
      final invoiceGrandTotal = invoice.total;

      for (final item in invoice.items) {
        final rowValues = <CellValue>[
          TextCellValue(dateStr),
          TextCellValue(invoiceNum),
          TextCellValue(statusStr),
          TextCellValue(customerName),
          TextCellValue(customerBusiness),
          TextCellValue(customerMobile),
          TextCellValue(customerGst),
          TextCellValue(item.productName),
          TextCellValue(item.hsnCode ?? ''),
          DoubleCellValue(item.quantity),
          TextCellValue(item.unit),
          DoubleCellValue(item.unitPrice),
          DoubleCellValue(item.subtotal),
          DoubleCellValue(item.gstAmount),
          DoubleCellValue(item.total),
          DoubleCellValue(invoiceGrandTotal),
        ];

        sheet.appendRow(rowValues);
        final currentRowIndex = sheet.maxRows - 1;

        // Apply styles
        for (int col = 0; col < rowValues.length; col++) {
          final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: currentRowIndex));
          // Numeric columns
          if (col == 9 || col == 11 || col == 12 || col == 13 || col == 14 || col == 15) {
            cell.cellStyle = numericStyle;
          } else {
            cell.cellStyle = dataStyle;
          }
        }
      }
    }

    // Auto-adjust column widths
    final colWidths = [14.0, 16.0, 14.0, 26.0, 24.0, 18.0, 20.0, 28.0, 14.0, 10.0, 10.0, 14.0, 16.0, 16.0, 16.0, 22.0];
    for (int i = 0; i < colWidths.length; i++) {
      sheet.setColumnWidth(i, colWidths[i]);
    }

    // Encode to bytes
    final List<int>? fileBytes = excel.save();
    if (fileBytes == null || fileBytes.isEmpty) {
      return null;
    }

    return Uint8List.fromList(fileBytes);
  }

  static String _generateFileName({
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final cleanFilterName = getFilterTitle(filter, customStart: customStart, customEnd: customEnd)
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]'), '_');
    final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    return 'Business_Data_${cleanFilterName}_$timestamp.xlsx';
  }

  /// Downloads the Excel file to the device's storage (e.g., Downloads folder on Android).
  /// Returns the saved file path if successful, or null if no data or failed.
  static Future<String?> downloadBusinessData({
    required List<InvoiceModel> invoices,
    required List<CustomerModel> customers,
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
  }) async {
    final bytes = generateExcelBytes(
      invoices: invoices,
      customers: customers,
      filter: filter,
      customStart: customStart,
      customEnd: customEnd,
    );

    if (bytes == null) {
      return null;
    }

    final fileName = _generateFileName(
      filter: filter,
      customStart: customStart,
      customEnd: customEnd,
    );

    Directory? targetDir;

    if (Platform.isAndroid) {
      // First try standard external Download directory
      final downloadDir = Directory('/storage/emulated/0/Download');
      if (await downloadDir.exists()) {
        targetDir = downloadDir;
      } else {
        // Fallback to getExternalStorageDirectory
        targetDir = await getExternalStorageDirectory();
      }
    } else {
      targetDir = await getApplicationDocumentsDirectory();
    }

    targetDir ??= await getApplicationDocumentsDirectory();

    final filePath = '${targetDir.path}/$fileName';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    return filePath;
  }

  /// Exports and shares the Excel file directly (e.g. to WhatsApp or system share dialog).
  static Future<bool> shareBusinessData({
    required List<InvoiceModel> invoices,
    required List<CustomerModel> customers,
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
    String businessName = 'Business',
  }) async {
    final bytes = generateExcelBytes(
      invoices: invoices,
      customers: customers,
      filter: filter,
      customStart: customStart,
      customEnd: customEnd,
    );

    if (bytes == null) {
      return false;
    }

    final fileName = _generateFileName(
      filter: filter,
      customStart: customStart,
      customEnd: customEnd,
    );

    final tempDir = await getTemporaryDirectory();
    final filePath = '${tempDir.path}/$fileName';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    final cleanFilterName = getFilterTitle(filter, customStart: customStart, customEnd: customEnd);

    await Share.shareXFiles(
      [XFile(filePath, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
      text: 'Business Sales and Customer Purchase Register ($cleanFilterName)',
      subject: 'Business Data Export - $businessName',
    );

    return true;
  }

  /// Backward-compatible alias for sharing
  static Future<bool> exportAndShareBusinessData({
    required List<InvoiceModel> invoices,
    required List<CustomerModel> customers,
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
    String businessName = 'Business',
  }) {
    return shareBusinessData(
      invoices: invoices,
      customers: customers,
      filter: filter,
      customStart: customStart,
      customEnd: customEnd,
      businessName: businessName,
    );
  }
}
