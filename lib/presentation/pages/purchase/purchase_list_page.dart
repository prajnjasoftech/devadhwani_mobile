import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/responsive/responsive.dart';
import '../../../data/models/purchase_model.dart';
import '../../bloc/purchase/purchase_bloc.dart';
import '../../widgets/adaptive/split_view.dart';

class PurchaseListPage extends StatefulWidget {
  const PurchaseListPage({super.key});

  @override
  State<PurchaseListPage> createState() => _PurchaseListPageState();
}

class _PurchaseListPageState extends State<PurchaseListPage> {
  final _scrollController = ScrollController();
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '\u20B9');
  final _dateFormat = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    context.read<PurchaseBloc>().add(LoadPurchases());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      context.read<PurchaseBloc>().add(LoadMorePurchases());
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenType = context.screenType;
    final isTablet = screenType != ScreenType.compact;

    return BlocConsumer<PurchaseBloc, PurchaseState>(
      listener: (context, state) {
        if (state is PurchaseLoaded && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) {
        if (state is PurchaseLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is PurchaseError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.message),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<PurchaseBloc>().add(LoadPurchases()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (state is PurchaseLoaded) {
          if (isTablet) return _buildTabletLayout(state);
          return _buildMobileLayout(state);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildMobileLayout(PurchaseLoaded state) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<PurchaseBloc>().add(RefreshPurchases());
        },
        child: state.purchases.isEmpty
            ? const Center(child: Text('No purchases found'))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: state.purchases.length + (state.isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= state.purchases.length) {
                    return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
                  }
                  return _buildPurchaseCard(state.purchases[index]);
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreatePurchaseDialog(context, state),
        icon: const Icon(Icons.add),
        label: const Text('New Purchase'),
      ),
    );
  }

  Widget _buildTabletLayout(PurchaseLoaded state) {
    return Scaffold(
      body: SplitView(
        master: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: Text('Purchases', style: Theme.of(context).textTheme.headlineSmall)),
                  FilledButton.icon(
                    onPressed: () => _showCreatePurchaseDialog(context, state),
                    icon: const Icon(Icons.add),
                    label: const Text('New Purchase'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  context.read<PurchaseBloc>().add(RefreshPurchases());
                },
                child: state.purchases.isEmpty
                    ? const Center(child: Text('No purchases found'))
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: state.purchases.length + (state.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.purchases.length) {
                            return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
                          }
                          final purchase = state.purchases[index];
                          final isSelected = state.selectedPurchase?.id == purchase.id;
                          return _buildPurchaseListTile(purchase, isSelected: isSelected, onTap: () => context.read<PurchaseBloc>().add(SelectPurchase(purchase)));
                        },
                      ),
              ),
            ),
          ],
        ),
        detail: state.selectedPurchase != null ? _buildPurchaseDetail(state.selectedPurchase!) : null,
      ),
    );
  }

  Widget _buildPurchaseCard(PurchaseModel purchase) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => context.read<PurchaseBloc>().add(SelectPurchase(purchase)),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      purchase.purchaseNumber,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _buildPaymentStatusChip(purchase.paymentStatus),
                ],
              ),
              const SizedBox(height: 12),
              Text(purchase.itemDescription, style: Theme.of(context).textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.store, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(child: Text(purchase.vendorName ?? 'Unknown Vendor', style: TextStyle(color: Colors.grey[600]))),
                  Text(_dateFormat.format(purchase.purchaseDate), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${purchase.quantity} ${purchase.unit ?? 'units'} @ ${_currencyFormat.format(purchase.unitPrice)}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  Text(_currencyFormat.format(purchase.totalAmount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPurchaseListTile(PurchaseModel purchase, {bool isSelected = false, VoidCallback? onTap}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isSelected ? Theme.of(context).colorScheme.primaryContainer.withAlpha(77) : null,
      child: ListTile(
        onTap: onTap,
        title: Text(purchase.itemDescription, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${purchase.purchaseNumber} - ${purchase.vendorName ?? 'Unknown'}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_currencyFormat.format(purchase.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
            _buildPaymentStatusChip(purchase.paymentStatus, small: true),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentStatusChip(String status, {bool small = false}) {
    Color color;
    switch (status.toLowerCase()) {
      case 'paid':
        color = Colors.green;
        break;
      case 'partially_paid':
        color = Colors.orange;
        break;
      default:
        color = Colors.red;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 6 : 8, vertical: small ? 2 : 4),
      decoration: BoxDecoration(color: color.withAlpha(26), borderRadius: BorderRadius.circular(4), border: Border.all(color: color.withAlpha(128))),
      child: Text(status.replaceAll('_', ' ').toUpperCase(), style: TextStyle(color: color, fontSize: small ? 10 : 12, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildPurchaseDetail(PurchaseModel purchase) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(purchase.purchaseNumber, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(_dateFormat.format(purchase.purchaseDate), style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              ),
              _buildPaymentStatusChip(purchase.paymentStatus),
            ],
          ),
          const SizedBox(height: 24),
          _buildDetailCard('Item Details', [
            _buildDetailRow('Description', purchase.itemDescription),
            _buildDetailRow('Category', purchase.categoryName ?? '-'),
            _buildDetailRow('Purpose', purchase.purposeName ?? '-'),
            _buildDetailRow('Quantity', '${purchase.quantity} ${purchase.unit ?? 'units'}'),
            _buildDetailRow('Unit Price', _currencyFormat.format(purchase.unitPrice)),
          ]),
          const SizedBox(height: 16),
          _buildDetailCard('Vendor', [
            _buildDetailRow('Name', purchase.vendorName ?? '-'),
            if (purchase.invoiceNumber != null) _buildDetailRow('Invoice #', purchase.invoiceNumber!),
          ]),
          const SizedBox(height: 16),
          _buildDetailCard('Payment', [
            _buildDetailRow('Total Amount', _currencyFormat.format(purchase.totalAmount), isHighlighted: true),
            _buildDetailRow('Paid Amount', _currencyFormat.format(purchase.paidAmount)),
            _buildDetailRow('Balance', _currencyFormat.format(purchase.balanceAmount), valueColor: purchase.balanceAmount > 0 ? Colors.red : Colors.green),
          ]),
          if (purchase.notes != null) ...[
            const SizedBox(height: 16),
            _buildDetailCard('Notes', [Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(purchase.notes!))]),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailCard(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: TextStyle(color: Colors.grey[600]))),
          Expanded(child: Text(value, style: TextStyle(fontWeight: isHighlighted ? FontWeight.bold : null, color: valueColor))),
        ],
      ),
    );
  }

  void _showCreatePurchaseDialog(BuildContext context, PurchaseLoaded state) {
    if (state.vendors.isEmpty || state.categories.isEmpty) {
      context.read<PurchaseBloc>().add(LoadPurchaseLookups());
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => BlocProvider.value(
          value: context.read<PurchaseBloc>(),
          child: const FluidWidth(
            maxWidth: Fluid.formMaxWidth,
            child: _CreatePurchaseForm(),
          ),
        ),
      ),
    );
  }
}

class _CreatePurchaseForm extends StatefulWidget {
  const _CreatePurchaseForm();

  @override
  State<_CreatePurchaseForm> createState() => _CreatePurchaseFormState();
}

class _CreatePurchaseFormState extends State<_CreatePurchaseForm> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitController = TextEditingController();
  final _unitPriceController = TextEditingController();
  final _invoiceController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _purchaseDate = DateTime.now();
  VendorModel? _selectedVendor;
  PurchaseCategoryModel? _selectedCategory;
  PurchasePurposeModel? _selectedPurpose;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<PurchaseBloc>();
    final state = bloc.state;
    if (state is PurchaseLoaded && (state.vendors.isEmpty || state.categories.isEmpty)) {
      bloc.add(LoadPurchaseLookups());
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _unitPriceController.dispose();
    _invoiceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PurchaseBloc, PurchaseState>(
      listener: (context, state) {
        if (state is PurchaseLoaded && state.createdPurchase != null) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final loadedState = state is PurchaseLoaded ? state : null;
        final isCreating = loadedState?.isCreating ?? false;

        return Scaffold(
          appBar: AppBar(
            title: const Text('New Purchase'),
            actions: [
              TextButton(
                onPressed: isCreating ? null : _handleSubmit,
                child: isCreating ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'),
              ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  title: const Text('Purchase Date'),
                  subtitle: Text(DateFormat('dd MMM yyyy').format(_purchaseDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(context: context, initialDate: _purchaseDate, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (date != null) setState(() => _purchaseDate = date);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<VendorModel>(
                  decoration: const InputDecoration(labelText: 'Vendor *', border: OutlineInputBorder()),
                  value: _selectedVendor,
                  items: (loadedState?.vendors ?? []).map((v) => DropdownMenuItem(value: v, child: Text(v.name))).toList(),
                  onChanged: (v) => setState(() => _selectedVendor = v),
                  validator: (v) => v == null ? 'Please select a vendor' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<PurchaseCategoryModel>(
                  decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                  value: _selectedCategory,
                  items: (loadedState?.categories ?? []).map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
                  onChanged: (c) => setState(() => _selectedCategory = c),
                  validator: (c) => c == null ? 'Please select a category' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<PurchasePurposeModel>(
                  decoration: const InputDecoration(labelText: 'Purpose', border: OutlineInputBorder()),
                  value: _selectedPurpose,
                  items: (loadedState?.purposes ?? []).map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                  onChanged: (p) => setState(() => _selectedPurpose = p),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Item Description *', border: OutlineInputBorder()),
                  maxLines: 2,
                  validator: (v) => v?.isEmpty ?? true ? 'Please enter item description' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        decoration: const InputDecoration(labelText: 'Quantity *', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v?.isEmpty ?? true) return 'Enter quantity';
                          if (double.tryParse(v!) == null) return 'Invalid number';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(labelText: 'Unit (e.g., kg, pcs)', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _unitPriceController,
                  decoration: const InputDecoration(labelText: 'Unit Price *', border: OutlineInputBorder(), prefixText: '\u20B9 '),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v?.isEmpty ?? true) return 'Enter unit price';
                    if (double.tryParse(v!) == null) return 'Invalid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(controller: _invoiceController, decoration: const InputDecoration(labelText: 'Invoice Number', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                TextFormField(controller: _notesController, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()), maxLines: 3),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final request = CreatePurchaseRequest(
      purchaseDate: _purchaseDate,
      vendorId: _selectedVendor!.id,
      categoryId: _selectedCategory!.id,
      purposeId: _selectedPurpose?.id,
      itemDescription: _descriptionController.text.trim(),
      quantity: double.parse(_quantityController.text),
      unit: _unitController.text.isEmpty ? null : _unitController.text.trim(),
      unitPrice: double.parse(_unitPriceController.text),
      invoiceNumber: _invoiceController.text.isEmpty ? null : _invoiceController.text.trim(),
      notes: _notesController.text.isEmpty ? null : _notesController.text.trim(),
    );

    context.read<PurchaseBloc>().add(CreatePurchase(request));
  }
}
