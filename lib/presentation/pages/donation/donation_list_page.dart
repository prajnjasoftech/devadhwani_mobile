import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/donation_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/donation/donation_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';

class DonationListPage extends StatefulWidget {
  const DonationListPage({super.key});

  @override
  State<DonationListPage> createState() => _DonationListPageState();
}

class _DonationListPageState extends State<DonationListPage> {
  final _scrollController = ScrollController();
  DonationModel? _selectedDonation;

  @override
  void initState() {
    super.initState();
    context.read<DonationBloc>()
      ..add(LoadDonations())
      ..add(LoadDonationLookups());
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
      context.read<DonationBloc>().add(LoadMoreDonations());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<DonationBloc>().add(RefreshDonations());
            },
          ),
        ],
      ),
      body: ResponsiveBuilder(
        compact: (context) => _buildCompactLayout(),
        expanded: (context) => _buildExpandedLayout(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateDonationDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildCompactLayout() {
    return _buildDonationList();
  }

  Widget _buildExpandedLayout() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _buildDonationList(),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 3,
          child: _buildDetailPanel(),
        ),
      ],
    );
  }

  Widget _buildDonationList() {
    return BlocConsumer<DonationBloc, DonationState>(
      listener: (context, state) {
        if (state is DonationLoaded && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              backgroundColor: state.message!.contains('success')
                  ? AppColors.success
                  : AppColors.error,
            ),
          );
        }
        if (state is DonationLoaded && state.createdDonation != null) {
          // Offer to print receipt
          _showPrintReceiptDialog(context, state.createdDonation!);
        }
      },
      builder: (context, state) {
        if (state is DonationLoading) {
          return const ListShimmer();
        }

        if (state is DonationError) {
          return ErrorState(
            message: state.message,
            onRetry: () {
              context.read<DonationBloc>().add(LoadDonations());
            },
          );
        }

        if (state is DonationLoaded) {
          if (state.donations.isEmpty) {
            return const EmptyState(
              icon: Icons.volunteer_activism_outlined,
              title: 'No donations yet',
              subtitle: 'Record your first donation',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<DonationBloc>().add(RefreshDonations());
              await context
                  .read<DonationBloc>()
                  .stream
                  .firstWhere((s) => s is DonationLoaded || s is DonationError);
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: state.donations.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= state.donations.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final donation = state.donations[index];
                final isSelected = _selectedDonation?.id == donation.id;

                return _DonationListItem(
                  donation: donation,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      _selectedDonation = donation;
                    });
                    context.read<DonationBloc>().add(SelectDonation(donation));
                  },
                );
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildDetailPanel() {
    if (_selectedDonation == null) {
      return Container(
        color: AppColors.background,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.volunteer_activism_outlined,
                size: 64,
                color: AppColors.textHint,
              ),
              SizedBox(height: 16),
              Text(
                'Select a donation to view details',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final donation = _selectedDonation!;

    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    donation.isAssetDonation
                        ? Icons.card_giftcard
                        : Icons.volunteer_activism,
                    size: 32,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation.donationNumber,
                        style: AppTextStyles.headline3,
                      ),
                      Text(
                        donation.donationDateFormatted ?? donation.donationDate,
                        style: AppTextStyles.subtitle2,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.print),
                  onPressed: () => _printDonationReceipt(context, donation),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Amount
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    donation.isAssetDonation ? 'Estimated Value' : 'Amount',
                    style: AppTextStyles.caption,
                  ),
                  Text(
                    donation.amountFormatted ?? Formatters.currency(donation.amount),
                    style: AppTextStyles.headline2.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Donor details
            _DetailSection(
              title: 'Donor Details',
              children: [
                _DetailRow(label: 'Name', value: donation.donorName),
                if (donation.donorPhone != null)
                  _DetailRow(label: 'Phone', value: donation.donorPhone!),
                if (donation.donorEmail != null)
                  _DetailRow(label: 'Email', value: donation.donorEmail!),
                if (donation.donorAddress != null)
                  _DetailRow(label: 'Address', value: donation.donorAddress!),
              ],
            ),
            const SizedBox(height: 16),

            // Donation details
            _DetailSection(
              title: 'Donation Details',
              children: [
                _DetailRow(label: 'Purpose', value: donation.donationHeadName ?? '-'),
                _DetailRow(
                  label: 'Type',
                  value: donation.isAssetDonation ? 'Asset Donation' : 'Financial',
                ),
                if (!donation.isAssetDonation && donation.paymentMethodLabel != null)
                  _DetailRow(label: 'Payment Mode', value: donation.paymentMethodLabel!),
                if (donation.referenceNumber != null)
                  _DetailRow(label: 'Reference', value: donation.referenceNumber!),
                if (donation.isAssetDonation && donation.assetTypeName != null)
                  _DetailRow(label: 'Asset Type', value: donation.assetTypeName!),
                if (donation.assetDescription != null)
                  _DetailRow(label: 'Description', value: donation.assetDescription!),
              ],
            ),

            if (donation.notes != null) ...[
              const SizedBox(height: 16),
              _DetailSection(
                title: 'Notes',
                children: [
                  Text(donation.notes!, style: AppTextStyles.body2),
                ],
              ),
            ],

            if (donation.receivedByName != null) ...[
              const SizedBox(height: 16),
              Text(
                'Received by: ${donation.receivedByName}',
                style: AppTextStyles.caption,
              ),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _printDonationReceipt(context, donation),
                icon: const Icon(Icons.print),
                label: const Text('Print Receipt'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateDonationDialog(BuildContext context) {
    final bloc = context.read<DonationBloc>();
    final state = bloc.state;

    List<DonationHeadModel> heads = [];
    List<AssetTypeModel> assetTypes = [];

    if (state is DonationLoaded) {
      heads = state.donationHeads;
      assetTypes = state.assetTypes;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => BlocProvider.value(
        value: bloc,
        child: _CreateDonationForm(
          donationHeads: heads,
          assetTypes: assetTypes,
        ),
      ),
    );
  }

  void _showPrintReceiptDialog(BuildContext context, DonationModel donation) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Print Receipt?'),
        content: const Text('Would you like to print the donation receipt?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _printDonationReceipt(context, donation);
            },
            child: const Text('Print'),
          ),
        ],
      ),
    );
  }

  Future<void> _printDonationReceipt(BuildContext context, DonationModel donation) async {
    final printerService = GetIt.instance<PrinterService>();

    if (!printerService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Printer not connected. Go to Settings to connect.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final user = context.read<AuthBloc>().currentUser;
    final templeName = user?.temple?.name ?? 'Temple';

    final receiptData = DonationReceiptData(
      donationNumber: donation.donationNumber,
      donorName: donation.donorName,
      donorPhone: donation.donorPhone,
      donorAddress: donation.donorAddress,
      donationHead: donation.donationHeadName ?? 'General',
      amount: donation.amount,
      paymentMethod: donation.paymentMethodLabel ?? donation.paymentMethod ?? 'Cash',
      referenceNumber: donation.referenceNumber,
      donationDate: donation.donationDateFormatted ?? donation.donationDate,
      receivedByName: donation.receivedByName,
      notes: donation.notes,
      isAssetDonation: donation.isAssetDonation,
      assetType: donation.assetTypeName,
      assetDescription: donation.assetDescription,
    );

    final receipt = DonationReceipt(
      donation: receiptData,
      templeName: templeName,
    );

    final bytes = receipt.generate();
    final success = await printerService.printBytes(bytes);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Donation receipt printed successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to print'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

class _DonationListItem extends StatelessWidget {
  final DonationModel donation;
  final bool isSelected;
  final VoidCallback onTap;

  const _DonationListItem({
    required this.donation,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary.withOpacity(0.08) : null,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            donation.isAssetDonation
                ? Icons.card_giftcard
                : Icons.volunteer_activism,
            color: AppColors.success,
          ),
        ),
        title: Text(
          donation.donorName,
          style: AppTextStyles.subtitle1,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              donation.donationHeadName ?? 'General',
              style: AppTextStyles.caption,
            ),
            Text(
              donation.donationDateFormatted ?? donation.donationDate,
              style: AppTextStyles.caption.copyWith(color: AppColors.textHint),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              donation.amountFormatted ?? Formatters.currency(donation.amount),
              style: AppTextStyles.subtitle2.copyWith(color: AppColors.success),
            ),
            Text(
              donation.donationNumber,
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.subtitle2.copyWith(color: AppColors.textHint)),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: AppTextStyles.body2)),
          Expanded(child: Text(value, style: AppTextStyles.body1)),
        ],
      ),
    );
  }
}

class _CreateDonationForm extends StatefulWidget {
  final List<DonationHeadModel> donationHeads;
  final List<AssetTypeModel> assetTypes;

  const _CreateDonationForm({
    required this.donationHeads,
    required this.assetTypes,
  });

  @override
  State<_CreateDonationForm> createState() => _CreateDonationFormState();
}

class _CreateDonationFormState extends State<_CreateDonationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _notesController = TextEditingController();
  final _assetDescController = TextEditingController();

  int? _selectedHeadId;
  String _donationType = 'financial';
  String _paymentMethod = 'cash';
  int? _selectedAssetTypeId;
  DateTime _donationDate = DateTime.now();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    _assetDescController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedHeadId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select donation purpose')),
      );
      return;
    }

    final request = CreateDonationRequest(
      donorName: _nameController.text.trim(),
      donorPhone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      donationHeadId: _selectedHeadId!,
      amount: double.parse(_amountController.text.trim()),
      donationType: _donationType,
      paymentMethod: _donationType == 'financial' ? _paymentMethod : null,
      referenceNumber: _referenceController.text.trim().isEmpty ? null : _referenceController.text.trim(),
      assetTypeId: _donationType == 'asset' ? _selectedAssetTypeId : null,
      assetDescription: _assetDescController.text.trim().isEmpty ? null : _assetDescController.text.trim(),
      donationDate: DateFormat('yyyy-MM-dd').format(_donationDate),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    context.read<DonationBloc>().add(CreateDonation(request));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('New Donation', style: AppTextStyles.headline3),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Donor name
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Donor Name *',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (v) => v?.isEmpty == true ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    // Phone
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        prefixIcon: Icon(Icons.phone),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),

                    // Donation head
                    DropdownButtonFormField<int>(
                      value: _selectedHeadId,
                      decoration: const InputDecoration(
                        labelText: 'Donation Purpose *',
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: widget.donationHeads
                          .map((h) => DropdownMenuItem(
                                value: h.id,
                                child: Text(h.name),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedHeadId = v),
                    ),
                    const SizedBox(height: 16),

                    // Donation type
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Financial'),
                            value: 'financial',
                            groupValue: _donationType,
                            onChanged: (v) => setState(() => _donationType = v!),
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Asset'),
                            value: 'asset',
                            groupValue: _donationType,
                            onChanged: (v) => setState(() => _donationType = v!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Amount
                    TextFormField(
                      controller: _amountController,
                      decoration: InputDecoration(
                        labelText: _donationType == 'asset' ? 'Estimated Value *' : 'Amount *',
                        prefixIcon: const Icon(Icons.currency_rupee),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v?.isEmpty == true) return 'Required';
                        if (double.tryParse(v!) == null) return 'Invalid amount';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Payment method or asset type
                    if (_donationType == 'financial') ...[
                      DropdownButtonFormField<String>(
                        value: _paymentMethod,
                        decoration: const InputDecoration(
                          labelText: 'Payment Method',
                          prefixIcon: Icon(Icons.payment),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'cash', child: Text('Cash')),
                          DropdownMenuItem(value: 'upi', child: Text('UPI')),
                          DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer')),
                          DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                        ],
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                      const SizedBox(height: 16),
                      if (_paymentMethod != 'cash')
                        TextFormField(
                          controller: _referenceController,
                          decoration: const InputDecoration(
                            labelText: 'Reference Number',
                            prefixIcon: Icon(Icons.numbers),
                          ),
                        ),
                    ] else ...[
                      DropdownButtonFormField<int>(
                        value: _selectedAssetTypeId,
                        decoration: const InputDecoration(
                          labelText: 'Asset Type',
                          prefixIcon: Icon(Icons.inventory),
                        ),
                        items: widget.assetTypes
                            .map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(t.name),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedAssetTypeId = v),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _assetDescController,
                        decoration: const InputDecoration(
                          labelText: 'Asset Description',
                          prefixIcon: Icon(Icons.description),
                        ),
                        maxLines: 2,
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        prefixIcon: Icon(Icons.note),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 24),

                    // Submit
                    ElevatedButton(
                      onPressed: _submit,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('Record Donation'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
