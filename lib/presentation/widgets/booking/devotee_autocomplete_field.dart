import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/devotee_model.dart';
import '../../bloc/booking/create_booking_bloc.dart';

class DevoteeAutocompleteField extends StatefulWidget {
  final Function(DevoteeModel) onDevoteeSelected;

  const DevoteeAutocompleteField({
    super.key,
    required this.onDevoteeSelected,
  });

  @override
  State<DevoteeAutocompleteField> createState() =>
      _DevoteeAutocompleteFieldState();
}

class _DevoteeAutocompleteFieldState extends State<DevoteeAutocompleteField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;
  bool _showDropdown = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      // Delay hiding dropdown to allow tap on items
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() => _showDropdown = false);
        }
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (query.length >= 3) {
        context.read<CreateBookingBloc>().add(SearchDevotees(query));
        setState(() => _showDropdown = true);
      } else {
        context.read<CreateBookingBloc>().add(ClearDevoteeSearch());
        setState(() => _showDropdown = false);
      }
    });
  }

  void _selectDevotee(DevoteeModel devotee) {
    widget.onDevoteeSelected(devotee);
    _controller.clear();
    context.read<CreateBookingBloc>().add(ClearDevoteeSearch());
    setState(() => _showDropdown = false);
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateBookingBloc, CreateBookingState>(
      buildWhen: (prev, curr) =>
          prev.devoteeSearchResults != curr.devoteeSearchResults ||
          prev.isSearchingDevotees != curr.isSearchingDevotees,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _controller,
              focusNode: _focusNode,
              decoration: InputDecoration(
                labelText: 'Search Devotee',
                hintText: 'Type 3+ letters to search...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: state.isSearchingDevotees
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _controller.clear();
                              context
                                  .read<CreateBookingBloc>()
                                  .add(ClearDevoteeSearch());
                              setState(() => _showDropdown = false);
                            },
                          )
                        : null,
              ),
              onChanged: _onSearchChanged,
            ),
            if (_showDropdown && state.devoteeSearchResults.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: state.devoteeSearchResults.length,
                  itemBuilder: (context, index) {
                    final devotee = state.devoteeSearchResults[index];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: Text(
                          devotee.name.isNotEmpty
                              ? devotee.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(devotee.name),
                      subtitle: Text(
                        [
                          if (devotee.nakshatraDisplayName != null)
                            devotee.nakshatraDisplayName,
                          if (devotee.gothram != null &&
                              devotee.gothram!.isNotEmpty)
                            devotee.gothram,
                        ].join(' | '),
                        style: AppTextStyles.caption,
                      ),
                      onTap: () => _selectDevotee(devotee),
                    );
                  },
                ),
              ),
            ],
            if (_showDropdown &&
                state.devoteeSearchResults.isEmpty &&
                !state.isSearchingDevotees &&
                _controller.text.length >= 3)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: AppColors.textHint),
                    const SizedBox(width: 8),
                    Text(
                      'No devotees found. Tap "Add Devotee" above.',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
