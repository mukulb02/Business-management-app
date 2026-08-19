import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/inventory_provider.dart';
import '../../models/inventory_item.dart';
import '../../utils/validators.dart';
import '../../utils/constants.dart';
import '../../widgets/primary_button.dart';

class AddEditInventoryScreen extends StatefulWidget {
  final String? itemId;
  const AddEditInventoryScreen({super.key, this.itemId});

  @override
  State<AddEditInventoryScreen> createState() => _AddEditInventoryScreenState();
}

class _AddEditInventoryScreenState extends State<AddEditInventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _unit = AppConstants.inventoryUnits.first;
  bool _saving = false;
  InventoryItem? _existing;

  bool get isEditing => widget.itemId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final provider = context.read<InventoryProvider>();
      _existing = provider.items.firstWhere((i) => i.id == widget.itemId, orElse: () => provider.items.first);
      final item = _existing!;
      _nameCtrl.text = item.name;
      _qtyCtrl.text = item.quantityAvailable.toString();
      _thresholdCtrl.text = item.lowStockThreshold.toString();
      _costCtrl.text = item.costPerUnit?.toString() ?? '';
      _supplierCtrl.text = item.supplier ?? '';
      _notesCtrl.text = item.notes ?? '';
      _unit = item.unit;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _thresholdCtrl.dispose();
    _costCtrl.dispose();
    _supplierCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<InventoryProvider>();
    try {
      final item = InventoryItem(
        id: _existing?.id ?? '',
        name: _nameCtrl.text.trim(),
        unit: _unit,
        quantityAvailable: double.parse(_qtyCtrl.text),
        lowStockThreshold: double.parse(_thresholdCtrl.text),
        costPerUnit: _costCtrl.text.trim().isEmpty ? null : double.tryParse(_costCtrl.text),
        supplier: _supplierCtrl.text.trim().isEmpty ? null : _supplierCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        updatedAt: DateTime.now(),
      );
      if (isEditing) {
        await provider.updateItem(item);
      } else {
        await provider.addItem(item);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Material'),
        content: Text('Delete "${_existing!.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<InventoryProvider>().deleteItem(_existing!.id);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Material' : 'Add Material'),
        actions: [
          if (isEditing) IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Material Name (e.g. 6x8 Wooden Frame Blank)'),
                validator: (v) => Validators.required(v, field: 'Name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _unit,
                items: AppConstants.inventoryUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                onChanged: (v) => setState(() => _unit = v!),
                decoration: const InputDecoration(labelText: 'Unit'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity Available'),
                      validator: (v) => Validators.positiveNumber(v, field: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _thresholdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Low Stock Alert Below'),
                      validator: (v) => Validators.positiveNumber(v, field: 'Threshold'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _costCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cost per Unit (₹, optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _supplierCtrl,
                decoration: const InputDecoration(labelText: 'Supplier (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: isEditing ? 'Save Changes' : 'Add Material', isLoading: _saving, onPressed: _save),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
