import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../shared/widgets/custom_text_field.dart';
import '../../domain/product_model.dart';
import '../../data/product_repository.dart';
import '../../providers/product_providers.dart';

class AddEditProductScreen extends ConsumerStatefulWidget {
  final String? productId;

  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _hsnCodeController = TextEditingController();
  final _cgstController = TextEditingController(text: '2.5');
  final _sgstController = TextEditingController(text: '2.5');
  final _igstController = TextEditingController();
  final _currentStockController = TextEditingController();
  final _minimumStockController = TextEditingController();
  
  bool _isActive = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cgstController.addListener(_calculateIgst);
    _sgstController.addListener(_calculateIgst);

    if (widget.productId != null) {
      final products = ref.read(productsStreamProvider).value;
      if (products != null) {
        try {
          final product = products.firstWhere((p) => p.id == widget.productId);
          _nameController.text = product.name;
          _hsnCodeController.text = product.hsnCode ?? '';
          _cgstController.text = product.cgst.toString();
          _sgstController.text = product.sgst.toString();
          _igstController.text = product.igst > 0 ? product.igst.toString() : '';
          _currentStockController.text = product.currentStock.toString();
          _minimumStockController.text = product.minimumStock.toString();
          _isActive = product.isActive;
        } catch (_) {}
      }
    }
  }

  void _calculateIgst() {
    // IGST calculation based on selling price removed as selling price is now customer-specific.
    // If you need to calculate a default IGST, it should be done elsewhere.
  }

  @override
  void dispose() {
    _cgstController.removeListener(_calculateIgst);
    _sgstController.removeListener(_calculateIgst);
    
    _nameController.dispose();
    _hsnCodeController.dispose();
    _cgstController.dispose();
    _sgstController.dispose();
    _igstController.dispose();
    _currentStockController.dispose();
    _minimumStockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    
    final name = _nameController.text.trim();
    final products = ref.read(productsStreamProvider).value;
    if (products != null) {
      final duplicate = products
          .where((p) => p.name.trim().toLowerCase() == name.toLowerCase() && p.id != (widget.productId ?? ''))
          .firstOrNull;
      if (duplicate != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('A product named "$name" already exists'),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(productRepositoryProvider);
      
      final now = DateTime.now();
      final id = widget.productId ?? const Uuid().v4();
      DateTime createdAt = now;
      if (widget.productId != null) {
        final products = ref.read(productsStreamProvider).value;
        final existing = products?.where((p) => p.id == widget.productId).firstOrNull;
        createdAt = existing?.createdAt ?? now;
      }
      
      final product = ProductModel(
        id: id,
        name: _nameController.text.trim(),
        hsnCode: _hsnCodeController.text.trim().isEmpty ? null : _hsnCodeController.text.trim(),
        cgst: double.tryParse(_cgstController.text.trim()) ?? 0.0,
        sgst: double.tryParse(_sgstController.text.trim()) ?? 0.0,
        igst: double.tryParse(_igstController.text.trim()) ?? 0.0,
        currentStock: double.tryParse(_currentStockController.text.trim()) ?? 0.0,
        minimumStock: double.tryParse(_minimumStockController.text.trim()) ?? 0.0,
        isActive: _isActive,
        createdAt: createdAt,
        updatedAt: now,
      );

      if (widget.productId == null) {
        await repository.create(product, id);
      } else {
        await repository.update(id, product.toMap());
      }
      
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving product: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.productId != null;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Product' : 'New Product', style: const TextStyle(fontWeight: FontWeight.w600)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSection(
                title: 'Basic Information',
                children: [
                  CustomTextField(
                    label: 'Product Name',
                    hint: 'Enter product name',
                    controller: _nameController,
                    validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                  ),
                  CustomTextField(
                    label: 'HSN Code',
                    hint: 'e.g. 2106 (optional)',
                    maxLength: 8,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    controller: _hsnCodeController,
                    validator: (val) {
                      final clean = val?.trim() ?? '';
                      if (clean.isEmpty) return null;
                      if (clean.length < 2 || clean.length > 8) {
                        return 'HSN must be 2 to 8 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status (Active/Inactive)', style: TextStyle(fontWeight: FontWeight.w500)),
                    value: _isActive,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (bool value) {
                      setState(() => _isActive = value);
                    },
                  ),
                ],
              ),
              _buildSection(
                title: 'Inventory',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'Current Stock',
                          hint: '0',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                          ],
                          controller: _currentStockController,
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty) {
                              final n = double.tryParse(val.trim());
                              if (n == null || n < 0) return 'Must be ≥ 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomTextField(
                          label: 'Minimum Stock',
                          hint: '0',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                          ],
                          controller: _minimumStockController,
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty) {
                              final n = double.tryParse(val.trim());
                              if (n == null || n < 0) return 'Must be ≥ 0';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _buildSection(
                title: 'Tax Details',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'CGST (%)',
                          hint: '2.5',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                          ],
                          controller: _cgstController,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Required';
                            final n = double.tryParse(val.trim());
                            if (n == null || n < 0 || n > 50) return 'Enter 0 to 50%';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomTextField(
                          label: 'SGST (%)',
                          hint: '2.5',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                          ],
                          controller: _sgstController,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Required';
                            final n = double.tryParse(val.trim());
                            if (n == null || n < 0 || n > 50) return 'Enter 0 to 50%';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  CustomTextField(
                    label: 'IGST (%)',
                    hint: 'e.g. 5 (optional)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    controller: _igstController,
                    validator: (val) {
                      if (val != null && val.trim().isNotEmpty) {
                        final n = double.tryParse(val.trim());
                        if (n == null || n < 0 || n > 100) return 'Enter 0 to 100%';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveProduct,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(
                  isEditing ? 'Update Product' : 'Save Product',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
          ),
        ),
      ),
    );
  }
}
