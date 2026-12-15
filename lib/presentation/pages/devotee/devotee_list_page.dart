import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/responsive/responsive.dart';
import '../../../data/models/devotee_model.dart';
import '../../bloc/devotee/devotee_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';

class DevoteeListPage extends StatefulWidget {
  const DevoteeListPage({super.key});

  @override
  State<DevoteeListPage> createState() => _DevoteeListPageState();
}

class _DevoteeListPageState extends State<DevoteeListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  DevoteeModel? _selectedDevotee;

  @override
  void initState() {
    super.initState();
    context.read<DevoteeBloc>().add(LoadDevotees());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<DevoteeBloc>().add(LoadMoreDevotees());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devotees'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<DevoteeBloc>().add(RefreshDevotees());
            },
          ),
        ],
      ),
      body: ResponsiveBuilder(
        compact: (context) => _buildCompactLayout(),
        expanded: (context) => _buildExpandedLayout(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDevoteeDialog(context),
        child: const Icon(Icons.person_add),
      ),
    );
  }

  Widget _buildCompactLayout() {
    return Column(
      children: [
        _buildSearchBar(),
        Expanded(child: _buildDevoteeList()),
      ],
    );
  }

  Widget _buildExpandedLayout() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildDevoteeList()),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 3,
          child: _buildDetailPanel(),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search devotees...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    context.read<DevoteeBloc>().add(ClearSearch());
                  },
                )
              : null,
        ),
        onChanged: (value) {
          if (value.length >= 2) {
            context.read<DevoteeBloc>().add(SearchDevotees(value));
          } else if (value.isEmpty) {
            context.read<DevoteeBloc>().add(ClearSearch());
          }
          setState(() {});
        },
      ),
    );
  }

  Widget _buildDevoteeList() {
    return BlocConsumer<DevoteeBloc, DevoteeState>(
      listener: (context, state) {
        if (state is DevoteeLoaded && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message!)),
          );
        }
      },
      builder: (context, state) {
        if (state is DevoteeLoading) {
          return const ListShimmer();
        }

        if (state is DevoteeError) {
          return ErrorState(
            message: state.message,
            onRetry: () {
              context.read<DevoteeBloc>().add(LoadDevotees());
            },
          );
        }

        if (state is DevoteeLoaded) {
          if (state.devotees.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              title: 'No devotees found',
              subtitle: state.searchQuery != null
                  ? 'No results for "${state.searchQuery}"'
                  : 'Add your first devotee',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<DevoteeBloc>().add(RefreshDevotees());
              await context
                  .read<DevoteeBloc>()
                  .stream
                  .firstWhere((s) => s is DevoteeLoaded || s is DevoteeError);
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: state.devotees.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= state.devotees.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final devotee = state.devotees[index];
                final isSelected = _selectedDevotee?.id == devotee.id;

                return _DevoteeListItem(
                  devotee: devotee,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      _selectedDevotee = devotee;
                    });
                    context.read<DevoteeBloc>().add(SelectDevotee(devotee));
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
    if (_selectedDevotee == null) {
      return Container(
        color: AppColors.background,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person_outline,
                size: 64,
                color: AppColors.textHint,
              ),
              SizedBox(height: 16),
              Text(
                'Select a devotee to view details',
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

    final devotee = _selectedDevotee!;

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
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: Text(
                    devotee.name.isNotEmpty ? devotee.name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        devotee.name,
                        style: AppTextStyles.headline3,
                      ),
                      if (devotee.phone != null)
                        Text(
                          devotee.phone!,
                          style: AppTextStyles.subtitle2,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showEditDevoteeDialog(context, devotee),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Details
            _DetailSection(
              title: 'Contact Information',
              children: [
                if (devotee.phone != null)
                  _DetailRow(label: 'Phone', value: devotee.phone!),
                if (devotee.email != null)
                  _DetailRow(label: 'Email', value: devotee.email!),
                if (devotee.address != null)
                  _DetailRow(label: 'Address', value: devotee.address!),
              ],
            ),
            const SizedBox(height: 16),

            _DetailSection(
              title: 'Spiritual Details',
              children: [
                if (devotee.nakshatraDisplayName != null)
                  _DetailRow(
                    label: 'Nakshatra',
                    value: devotee.nakshatraDisplayName!,
                  ),
                if (devotee.gothram != null)
                  _DetailRow(label: 'Gothram', value: devotee.gothram!),
              ],
            ),

            if (devotee.notes != null) ...[
              const SizedBox(height: 16),
              _DetailSection(
                title: 'Notes',
                children: [
                  Text(devotee.notes!, style: AppTextStyles.body2),
                ],
              ),
            ],

            if (devotee.bookingsCount != null && devotee.bookingsCount! > 0) ...[
              const SizedBox(height: 24),
              Card(
                color: AppColors.primary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.book, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Text(
                        '${devotee.bookingsCount} booking(s)',
                        style: AppTextStyles.subtitle1.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddDevoteeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => _DevoteeFormDialog(
        title: 'Add Devotee',
        onSubmit: (request) {
          context.read<DevoteeBloc>().add(CreateDevotee(request));
        },
      ),
    );
  }

  void _showEditDevoteeDialog(BuildContext context, DevoteeModel devotee) {
    showDialog(
      context: context,
      builder: (dialogContext) => _DevoteeFormDialog(
        title: 'Edit Devotee',
        devotee: devotee,
        onSubmit: (request) {
          context.read<DevoteeBloc>().add(UpdateDevotee(devotee.id, request));
        },
      ),
    );
  }
}

class _DevoteeListItem extends StatelessWidget {
  final DevoteeModel devotee;
  final bool isSelected;
  final VoidCallback onTap;

  const _DevoteeListItem({
    required this.devotee,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary.withOpacity(0.08) : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Text(
            devotee.name.isNotEmpty ? devotee.name[0].toUpperCase() : '?',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
        title: Text(
          devotee.name,
          style: AppTextStyles.subtitle1,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (devotee.phone != null)
              Text(devotee.phone!, style: AppTextStyles.caption),
            if (devotee.nakshatraDisplayName != null)
              Text(
                devotee.nakshatraDisplayName!,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.secondary,
                ),
              ),
          ],
        ),
        trailing: isSelected ? const Icon(Icons.chevron_right) : null,
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.subtitle2.copyWith(
            color: AppColors.textHint,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: AppTextStyles.body2),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.body1),
          ),
        ],
      ),
    );
  }
}

class _DevoteeFormDialog extends StatefulWidget {
  final String title;
  final DevoteeModel? devotee;
  final void Function(CreateDevoteeRequest) onSubmit;

  const _DevoteeFormDialog({
    required this.title,
    this.devotee,
    required this.onSubmit,
  });

  @override
  State<_DevoteeFormDialog> createState() => _DevoteeFormDialogState();
}

class _DevoteeFormDialogState extends State<_DevoteeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _gothramController;
  late final TextEditingController _notesController;
  int? _selectedNakshatraId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.devotee?.name);
    _phoneController = TextEditingController(text: widget.devotee?.phone);
    _emailController = TextEditingController(text: widget.devotee?.email);
    _addressController = TextEditingController(text: widget.devotee?.address);
    _gothramController = TextEditingController(text: widget.devotee?.gothram);
    _notesController = TextEditingController(text: widget.devotee?.notes);
    _selectedNakshatraId = widget.devotee?.nakshatraId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _gothramController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final request = CreateDevoteeRequest(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      address: _addressController.text.trim().isEmpty
          ? null
          : _addressController.text.trim(),
      nakshatraId: _selectedNakshatraId,
      gothram: _gothramController.text.trim().isEmpty
          ? null
          : _gothramController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    widget.onSubmit(request);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.8,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name *',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _gothramController,
                  decoration: const InputDecoration(
                    labelText: 'Gothram',
                    prefixIcon: Icon(Icons.family_restroom),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.devotee == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
