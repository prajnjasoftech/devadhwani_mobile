import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/deity_detail_model.dart';
import '../../bloc/deity/deity_form_cubit.dart';
import '../../widgets/common/error_state.dart';

/// Add or edit a deity, matching the web DeityForm: name, Sanskrit name,
/// description, type, display order, active flag and an image.
class DeityFormPage extends StatelessWidget {
  const DeityFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DeityFormCubit>();

    return BlocConsumer<DeityFormCubit, DeityFormState>(
      listenWhen: (previous, current) =>
          current.status == DeityFormStatus.saved ||
          // A failed save (validation errors also show under their fields).
          (current.error != null &&
              current.status == DeityFormStatus.ready &&
              previous.status == DeityFormStatus.saving),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == DeityFormStatus.saved) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                cubit.isEdit
                    ? 'Deity updated successfully'
                    : 'Deity created successfully',
              ),
            ),
          );
          Navigator.of(context).pop(true);
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      buildWhen: (previous, current) =>
          // Rebuild the scaffold only when switching between loading,
          // load error and the form; the form handles its own updates.
          _section(previous.status) != _section(current.status),
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(cubit.isEdit ? 'Edit Deity' : 'Add Deity'),
          ),
          body: switch (_section(state.status)) {
            _Section.loading =>
              const Center(child: CircularProgressIndicator()),
            _Section.error => ErrorState(
                message: state.error ?? 'Failed to fetch deity',
                onRetry: cubit.load,
              ),
            _Section.form => _DeityForm(deity: state.deity),
          },
        );
      },
    );
  }

  static _Section _section(DeityFormStatus status) => switch (status) {
        DeityFormStatus.loading => _Section.loading,
        DeityFormStatus.loadFailed => _Section.error,
        _ => _Section.form,
      };
}

enum _Section { loading, error, form }

class _DeityForm extends StatefulWidget {
  final DeityDetailModel? deity;

  const _DeityForm({this.deity});

  @override
  State<_DeityForm> createState() => _DeityFormState();
}

class _DeityFormState extends State<_DeityForm> {
  static const _maxImageBytes = 2 * 1024 * 1024; // backend: image max:2048 KB

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _sanskritController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _orderController;
  late DeityType _deityType;
  late bool _isActive;
  String? _pickedImagePath;

  @override
  void initState() {
    super.initState();
    final deity = widget.deity;
    _nameController = TextEditingController(text: deity?.name ?? '');
    _sanskritController =
        TextEditingController(text: deity?.sanskritName ?? '');
    _descriptionController =
        TextEditingController(text: deity?.description ?? '');
    _orderController =
        TextEditingController(text: (deity?.displayOrder ?? 0).toString());
    // New deities default to "Sub Deity", as on the web form.
    _deityType = deity?.deityType ?? DeityType.sub;
    _isActive = deity?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sanskritController.dispose();
    _descriptionController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final size = await picked.length();
      if (!mounted) return;
      if (size > _maxImageBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image must be 2 MB or smaller'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      setState(() => _pickedImagePath = picked.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open the ${source == ImageSource.camera ? 'camera' : 'gallery'}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    context.read<DeityFormCubit>().save(
          DeityRequest(
            name: _nameController.text.trim(),
            sanskritName: optional(_sanskritController),
            description: optional(_descriptionController),
            deityType: _deityType,
            displayOrder: int.tryParse(_orderController.text.trim()) ?? 0,
            isActive: _isActive,
            imagePath: _pickedImagePath,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeityFormCubit, DeityFormState>(
      builder: (context, state) {
        final saving = state.status == DeityFormStatus.saving;
        final errors = state.fieldErrors;

        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildImagePicker(errors['image'], enabled: !saving),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Deity Name *',
                  prefixIcon: const Icon(Icons.auto_awesome),
                  errorText: errors['name'],
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Deity name is required';
                  if (v.length > 255) return 'Must be 255 characters or fewer';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sanskritController,
                enabled: !saving,
                decoration: InputDecoration(
                  labelText: 'Sanskrit Name',
                  prefixIcon: const Icon(Icons.translate),
                  errorText: errors['sanskrit_name'],
                ),
                validator: (value) => (value?.trim().length ?? 0) > 255
                    ? 'Must be 255 characters or fewer'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                enabled: !saving,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brief description of the deity...',
                  alignLabelWithHint: true,
                  errorText: errors['description'],
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<DeityType>(
                value: _deityType,
                decoration: InputDecoration(
                  labelText: 'Deity Type *',
                  prefixIcon: const Icon(Icons.category_outlined),
                  errorText: errors['deity_type'],
                ),
                items: DeityType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _deityType = value);
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _orderController,
                enabled: !saving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Display Order',
                  helperText: 'Lower numbers are listed first',
                  prefixIcon: const Icon(Icons.format_list_numbered),
                  errorText: errors['display_order'],
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return null; // sent as 0
                  return int.tryParse(v) == null
                      ? 'Enter a whole number'
                      : null;
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle: const Text(
                  'Inactive deities are hidden when booking poojas',
                ),
                value: _isActive,
                onChanged: saving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.deity == null
                              ? 'Create Deity'
                              : 'Update Deity',
                        ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImagePicker(String? error, {required bool enabled}) {
    final existingUrl = widget.deity?.imageUrl;
    Widget preview;
    if (_pickedImagePath != null) {
      preview = Image.file(File(_pickedImagePath!), fit: BoxFit.cover);
    } else if (existingUrl != null && existingUrl.isNotEmpty) {
      preview = CachedNetworkImage(
        imageUrl: existingUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator()),
        errorWidget: (_, __, ___) => const _ImagePlaceholder(),
      );
    } else {
      preview = const _ImagePlaceholder();
    }
    final hasImage = _pickedImagePath != null ||
        (existingUrl != null && existingUrl.isNotEmpty);

    return Column(
      children: [
        GestureDetector(
          onTap: enabled ? _showImageSourceSheet : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 128,
              height: 128,
              color: AppColors.surfaceVariant,
              child: preview,
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: enabled ? _showImageSourceSheet : null,
          icon: const Icon(Icons.image_outlined),
          label: Text(hasImage ? 'Change Image' : 'Upload Image'),
        ),
        Text(
          error ?? 'PNG, JPG up to 2MB',
          style: AppTextStyles.caption.copyWith(
            color: error != null ? AppColors.error : null,
          ),
        ),
      ],
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('🙏', style: TextStyle(fontSize: 48)));
  }
}
