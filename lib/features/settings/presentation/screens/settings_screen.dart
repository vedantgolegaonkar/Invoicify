import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../invoices/providers/invoice_providers.dart';
import '../../../customers/providers/customer_providers.dart';
import '../../../settings/providers/business_providers.dart';
import '../../../../services/excel_export_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          _buildSettingsItem(context, 'Business Profile', Icons.storefront_outlined, '/settings/business-profile'),
          _buildSettingsItem(context, 'Invoice Settings', Icons.receipt_long_outlined, '/settings/invoice-settings'),
          const Divider(),
          Consumer(
            builder: (context, ref, child) {
              return ListTile(
                leading: const Icon(Icons.cloud_upload_outlined),
                title: const Text('Backup Data'),
                subtitle: const Text('Live synced to cloud'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Your data is securely backed up and synced to the cloud in real-time.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
              );
            }
          ),
          ListTile(
            leading: const Icon(Icons.table_view_outlined, color: Colors.green),
            title: const Text('Export Business Data'),
            subtitle: const Text('Export customer purchases & invoice data to Excel (.xlsx)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showExportDateFilterDialog(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Version 1.0.0'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Invoicify',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.receipt_long, size: 48),
                children: const [
                  Text('A comprehensive billing and inventory management application by Herambh Software Technologies and Solutions.'),
                ],
              );
            },
          ),
          const Divider(),
          _buildSettingsItem(context, 'Terms & Conditions', Icons.description_outlined, '/settings/terms-conditions'),
          _buildSettingsItem(context, 'Privacy Policy', Icons.privacy_tip_outlined, '/settings/privacy-policy'),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
            title: const Text('Delete Account', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            subtitle: const Text('Permanently delete your account and all associated data', style: TextStyle(fontSize: 12, color: Colors.grey)),
            onTap: () => _confirmDeleteAccount(context, ref),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('Delete Account?'),
          ],
        ),
        content: const Text(
          'This action is irreversible.\n\nAll your account details, business profile, customers, inventory products, and invoices stored in the cloud will be permanently deleted.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.of(ctx).pop();
              // Show loading overlay
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (dialogCtx) => const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.red),
                          SizedBox(height: 16),
                          Text('Deleting all account data...'),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              try {
                await ref.read(authNotifierProvider.notifier).deleteAccount();
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account and all associated data deleted successfully.')),
                  );
                  context.go('/login');
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error deleting account: $e')),
                  );
                }
              }
            },
            child: const Text('Delete Permanently', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showExportDateFilterDialog(BuildContext context, WidgetRef ref) {
    ExportDateFilter selectedFilter = ExportDateFilter.thisMonth;
    DateTime? customStart;
    DateTime? customEnd;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filterOptions = [
              (ExportDateFilter.today, 'Today', Icons.today_outlined),
              (ExportDateFilter.thisMonth, 'This Month', Icons.calendar_month_outlined),
              (ExportDateFilter.last30Days, 'Last 30 Days', Icons.history_outlined),
              (ExportDateFilter.thisFinancialYear, 'This Financial Year', Icons.account_balance_outlined),
              (ExportDateFilter.allTime, 'All Time', Icons.all_inclusive_outlined),
              (ExportDateFilter.custom, 'Custom Range...', Icons.date_range_outlined),
            ];

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.table_view_outlined, color: Colors.green.shade700, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Export Business Data',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Select a date range for Excel (.xlsx) export',
                              style: TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  ...filterOptions.map((opt) {
                    final isSelected = selectedFilter == opt.$1;
                    String subtitle = '';
                    if (opt.$1 == ExportDateFilter.custom && customStart != null && customEnd != null) {
                      final fmt = DateFormat('dd MMM yyyy');
                      subtitle = '${fmt.format(customStart!)} - ${fmt.format(customEnd!)}';
                    }

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                      leading: Icon(opt.$3, color: isSelected ? Colors.green.shade700 : Colors.grey.shade600),
                      title: Text(
                        opt.$2,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.green.shade800 : Colors.black87,
                        ),
                      ),
                      subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(color: Colors.green.shade700, fontSize: 12)) : null,
                      trailing: isSelected
                          ? Icon(Icons.check_circle, color: Colors.green.shade700)
                          : const Icon(Icons.circle_outlined, color: Colors.grey),
                      onTap: () async {
                        if (opt.$1 == ExportDateFilter.custom) {
                          final picked = await showDateRangePicker(
                            context: ctx,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                            initialDateRange: DateTimeRange(
                              start: customStart ?? DateTime.now().subtract(const Duration(days: 30)),
                              end: customEnd ?? DateTime.now(),
                            ),
                          );
                          if (picked != null) {
                            setModalState(() {
                              selectedFilter = ExportDateFilter.custom;
                              customStart = picked.start;
                              customEnd = picked.end.add(const Duration(hours: 23, minutes: 59, seconds: 59));
                            });
                          }
                        } else {
                          setModalState(() {
                            selectedFilter = opt.$1;
                          });
                        }
                      },
                    );
                  }),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF1E293B),
                              side: BorderSide(color: Colors.grey.shade400),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.file_download_outlined),
                            label: const Text('Download', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _handleExport(
                                context,
                                ref,
                                filter: selectedFilter,
                                customStart: customStart,
                                customEnd: customEnd,
                                isDownload: true,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Share / WhatsApp', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _handleExport(
                                context,
                                ref,
                                filter: selectedFilter,
                                customStart: customStart,
                                customEnd: customEnd,
                                isDownload: false,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleExport(
    BuildContext context,
    WidgetRef ref, {
    required ExportDateFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
    required bool isDownload,
  }) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Colors.green),
                const SizedBox(height: 16),
                Text(
                  isDownload ? 'Saving Excel to device...' : 'Preparing Excel for sharing...',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final invoices = ref.read(invoicesStreamProvider).value ?? [];
      final customers = ref.read(customersStreamProvider).value ?? [];
      final business = ref.read(primaryBusinessProvider);

      if (isDownload) {
        final savedPath = await ExcelExportService.downloadBusinessData(
          invoices: invoices,
          customers: customers,
          filter: filter,
          customStart: customStart,
          customEnd: customEnd,
        );

        if (context.mounted) {
          Navigator.of(context, rootNavigator: true).pop(); // dismiss loading

          if (savedPath == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No invoice records found for the selected date range.'),
                backgroundColor: Colors.orange,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Excel file downloaded successfully!\nSaved to: $savedPath'),
                backgroundColor: Colors.green.shade700,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        }
      } else {
        final success = await ExcelExportService.shareBusinessData(
          invoices: invoices,
          customers: customers,
          filter: filter,
          customStart: customStart,
          customEnd: customEnd,
          businessName: business?.businessName ?? 'Invoicify',
        );

        if (context.mounted) {
          Navigator.of(context, rootNavigator: true).pop(); // dismiss loading

          if (!success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No invoice records found for the selected date range.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildSettingsItem(BuildContext context, String title, IconData icon, String route) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(route),
    );
  }
}

