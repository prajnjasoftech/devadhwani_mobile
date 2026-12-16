import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/responsive/responsive.dart';
import '../../../data/models/expense_model.dart';
import '../../bloc/expense/expense_bloc.dart';
import '../../widgets/adaptive/split_view.dart';
import '../../widgets/adaptive/responsive_form.dart';

class ExpenseListPage extends StatefulWidget {
  const ExpenseListPage({super.key});

  @override
  State<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends State<ExpenseListPage> {
  final _scrollController = ScrollController();
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '\u20B9');
  final _dateFormat = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(LoadExpenses());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<ExpenseBloc>().add(LoadMoreExpenses());
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenType = context.screenType;
    final isTablet = screenType != ScreenType.compact;

    return BlocConsumer<ExpenseBloc, ExpenseState>(
      listener: (context, state) {
        if (state is ExpenseLoaded && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message!)),
          );
        }
      },
      builder: (context, state) {
        if (state is ExpenseLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ExpenseError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.message),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<ExpenseBloc>().add(LoadExpenses()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (state is ExpenseLoaded) {
          if (isTablet) {
            return _buildTabletLayout(state);
          }
          return _buildMobileLayout(state);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildMobileLayout(ExpenseLoaded state) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<ExpenseBloc>().add(RefreshExpenses());
        },
        child: state.expenses.isEmpty
            ? const Center(child: Text('No expenses found'))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: state.expenses.length + (state.isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= state.expenses.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  return _buildExpenseCard(state.expenses[index]);
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateExpenseDialog(context, state),
        icon: const Icon(Icons.add),
        label: const Text('New Expense'),
      ),
    );
  }

  Widget _buildTabletLayout(ExpenseLoaded state) {
    return Scaffold(
      body: SplitView(
        master: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Expenses',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showCreateExpenseDialog(context, state),
                    icon: const Icon(Icons.add),
                    label: const Text('New Expense'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  context.read<ExpenseBloc>().add(RefreshExpenses());
                },
                child: state.expenses.isEmpty
                    ? const Center(child: Text('No expenses found'))
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: state.expenses.length + (state.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.expenses.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          final expense = state.expenses[index];
                          final isSelected = state.selectedExpense?.id == expense.id;
                          return _buildExpenseListTile(
                            expense,
                            isSelected: isSelected,
                            onTap: () => context.read<ExpenseBloc>().add(SelectExpense(expense)),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
        detail: state.selectedExpense != null ? _buildExpenseDetail(state.selectedExpense!) : null,
      ),
    );
  }

  Widget _buildExpenseCard(ExpenseModel expense) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => context.read<ExpenseBloc>().add(SelectExpense(expense)),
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
                      expense.expenseNumber,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _buildPaymentMethodChip(expense.paymentMethod),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                expense.description,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.category, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      expense.categoryName ?? 'Uncategorized',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                  Text(
                    _dateFormat.format(expense.expenseDate),
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (expense.paidTo != null)
                    Text(
                      'Paid to: ${expense.paidTo}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    )
                  else
                    const SizedBox.shrink(),
                  Text(
                    _currencyFormat.format(expense.amount),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.red[700],
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseListTile(
    ExpenseModel expense, {
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isSelected ? Theme.of(context).colorScheme.primaryContainer.withAlpha(77) : null,
      child: ListTile(
        onTap: onTap,
        title: Text(expense.description, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${expense.expenseNumber} - ${expense.categoryName ?? 'Uncategorized'}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _currencyFormat.format(expense.amount),
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red[700]),
            ),
            Text(
              _dateFormat.format(expense.expenseDate),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodChip(String method) {
    IconData icon;
    switch (method.toLowerCase()) {
      case 'cash':
        icon = Icons.money;
        break;
      case 'upi':
        icon = Icons.phone_android;
        break;
      case 'bank_transfer':
        icon = Icons.account_balance;
        break;
      case 'card':
        icon = Icons.credit_card;
        break;
      default:
        icon = Icons.payment;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey[700]),
          const SizedBox(width: 4),
          Text(
            method.replaceAll('_', ' ').toUpperCase(),
            style: TextStyle(color: Colors.grey[700], fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseDetail(ExpenseModel expense) {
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
                    Text(expense.expenseNumber, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(_dateFormat.format(expense.expenseDate), style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              ),
              _buildPaymentMethodChip(expense.paymentMethod),
            ],
          ),
          const SizedBox(height: 24),
          _buildDetailCard('Expense Details', [
            _buildDetailRow('Description', expense.description),
            _buildDetailRow('Category', expense.categoryName ?? '-'),
            _buildDetailRow('Amount', _currencyFormat.format(expense.amount), isHighlighted: true, valueColor: Colors.red[700]),
          ]),
          const SizedBox(height: 16),
          _buildDetailCard('Payment', [
            _buildDetailRow('Method', expense.paymentMethod.replaceAll('_', ' ').toUpperCase()),
            if (expense.paidTo != null) _buildDetailRow('Paid To', expense.paidTo!),
            if (expense.referenceNumber != null) _buildDetailRow('Reference #', expense.referenceNumber!),
          ]),
          if (expense.notes != null) ...[
            const SizedBox(height: 16),
            _buildDetailCard('Notes', [
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(expense.notes!)),
            ]),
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
          Expanded(
            child: Text(value, style: TextStyle(fontWeight: isHighlighted ? FontWeight.bold : null, color: valueColor)),
          ),
        ],
      ),
    );
  }

  void _showCreateExpenseDialog(BuildContext context, ExpenseLoaded state) {
    if (state.categories.isEmpty) {
      context.read<ExpenseBloc>().add(LoadExpenseCategories());
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => BlocProvider.value(
          value: context.read<ExpenseBloc>(),
          child: const FluidWidth(
            maxWidth: Fluid.formMaxWidth,
            child: _CreateExpenseForm(),
          ),
        ),
      ),
    );
  }
}

class _CreateExpenseForm extends StatefulWidget {
  const _CreateExpenseForm();

  @override
  State<_CreateExpenseForm> createState() => _CreateExpenseFormState();
}

class _CreateExpenseFormState extends State<_CreateExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _paidToController = TextEditingController();
  final _referenceController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _expenseDate = DateTime.now();
  ExpenseCategoryModel? _selectedCategory;
  String _paymentMethod = 'cash';

  final List<String> _paymentMethods = ['cash', 'upi', 'bank_transfer', 'card', 'cheque'];

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ExpenseBloc>();
    final state = bloc.state;
    if (state is ExpenseLoaded && state.categories.isEmpty) {
      bloc.add(LoadExpenseCategories());
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _paidToController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ExpenseBloc, ExpenseState>(
      listener: (context, state) {
        if (state is ExpenseLoaded && state.createdExpense != null) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final loadedState = state is ExpenseLoaded ? state : null;
        final isCreating = loadedState?.isCreating ?? false;

        return Scaffold(
          appBar: AppBar(
            title: const Text('New Expense'),
            actions: [
              TextButton(
                onPressed: isCreating ? null : _handleSubmit,
                child: isCreating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save'),
              ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  title: const Text('Expense Date'),
                  subtitle: Text(DateFormat('dd MMM yyyy').format(_expenseDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _expenseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) setState(() => _expenseDate = date);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ExpenseCategoryModel>(
                  decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                  value: _selectedCategory,
                  items: (loadedState?.categories ?? []).map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
                  onChanged: (c) => setState(() => _selectedCategory = c),
                  validator: (c) => c == null ? 'Please select a category' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description *', border: OutlineInputBorder()),
                  maxLines: 2,
                  validator: (v) => v?.isEmpty ?? true ? 'Please enter description' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(labelText: 'Amount *', border: OutlineInputBorder(), prefixText: '\u20B9 '),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v?.isEmpty ?? true) return 'Enter amount';
                    if (double.tryParse(v!) == null) return 'Invalid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Payment Method *', border: OutlineInputBorder()),
                  value: _paymentMethod,
                  items: _paymentMethods.map((m) => DropdownMenuItem(value: m, child: Text(m.replaceAll('_', ' ').toUpperCase()))).toList(),
                  onChanged: (m) => setState(() => _paymentMethod = m ?? 'cash'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _paidToController,
                  decoration: const InputDecoration(labelText: 'Paid To', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _referenceController,
                  decoration: const InputDecoration(labelText: 'Reference Number', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final request = CreateExpenseRequest(
      expenseDate: _expenseDate,
      categoryId: _selectedCategory!.id,
      description: _descriptionController.text.trim(),
      amount: double.parse(_amountController.text),
      paidTo: _paidToController.text.isEmpty ? null : _paidToController.text.trim(),
      paymentMethod: _paymentMethod,
      referenceNumber: _referenceController.text.isEmpty ? null : _referenceController.text.trim(),
      notes: _notesController.text.isEmpty ? null : _notesController.text.trim(),
    );

    context.read<ExpenseBloc>().add(CreateExpense(request));
  }
}
