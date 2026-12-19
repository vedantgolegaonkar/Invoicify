import 'package:flutter_test/flutter_test.dart';
import 'package:mayuresh_gruh_udyog/services/excel_export_service.dart';

void main() {
  group('ExcelExportService Date Filtering Tests', () {
    test('Today filter returns start and end of current day', () {
      final (start, end) = ExcelExportService.getDateRangeForFilter(ExportDateFilter.today);
      expect(start, isNotNull);
      expect(end, isNotNull);
      final now = DateTime.now();
      expect(start!.day, equals(now.day));
      expect(start.month, equals(now.month));
      expect(start.year, equals(now.year));
      expect(end!.day, equals(now.day));
    });

    test('All Time filter returns null boundaries', () {
      final (start, end) = ExcelExportService.getDateRangeForFilter(ExportDateFilter.allTime);
      expect(start, isNull);
      expect(end, isNull);
    });

    test('Financial Year filter starts on April 1', () {
      final (start, end) = ExcelExportService.getDateRangeForFilter(ExportDateFilter.thisFinancialYear);
      expect(start, isNotNull);
      expect(end, isNotNull);
      expect(start!.month, equals(4));
      expect(start.day, equals(1));
      expect(end!.month, equals(3));
      expect(end.day, equals(31));
    });

    test('Title generation matches filter', () {
      expect(ExcelExportService.getFilterTitle(ExportDateFilter.today), equals('Today'));
      expect(ExcelExportService.getFilterTitle(ExportDateFilter.thisMonth), equals('This Month'));
      expect(ExcelExportService.getFilterTitle(ExportDateFilter.allTime), equals('All Time'));
    });
  });
}
