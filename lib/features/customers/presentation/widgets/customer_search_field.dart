import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Rounded SaaS-style search input with leading icon, clear button, and
/// subtle activity indicator when a debounced query is running.
class CustomerSearchField extends StatelessWidget {
  const CustomerSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.isSearching = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: colors.primaryText,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: 'Search customers by name',
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: colors.mutedText,
          fontSize: 14.5,
        ),
        filled: true,
        fillColor: theme.colorScheme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: colors.mutedText,
          size: 21,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final hasText = value.text.isNotEmpty;
            if (!hasText && !isSearching) return const SizedBox.shrink();

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSearching)
                  Padding(
                    padding: EdgeInsets.only(right: hasText ? 4 : 14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                if (hasText)
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: colors.mutedText,
                    ),
                    tooltip: 'Clear search',
                    onPressed: onClear,
                  ),
              ],
            );
          },
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
