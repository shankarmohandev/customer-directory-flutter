import 'package:flutter/material.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_theme.dart';

/// Reusable centered error state with an accessible Retry action.
class CustomerErrorView extends StatelessWidget {
  const CustomerErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.errorType,
    this.title,
  });

  final String message;
  final VoidCallback onRetry;
  final ApiErrorType? errorType;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    final isNetwork =
        errorType == ApiErrorType.noInternet ||
        errorType == ApiErrorType.timeout;
    final resolvedTitle =
        title ??
        switch (errorType) {
          ApiErrorType.noInternet => 'No internet connection',
          ApiErrorType.timeout => 'Connection timed out',
          ApiErrorType.notFound => 'Customer not found',
          _ => 'Unable to load data',
        };

    final iconData = switch (errorType) {
      ApiErrorType.noInternet => Icons.wifi_off_rounded,
      ApiErrorType.timeout => Icons.timer_off_outlined,
      ApiErrorType.notFound => Icons.person_off_outlined,
      _ => Icons.cloud_off_rounded,
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: isNetwork
                        ? colors.warningBackground
                        : colors.errorBackground,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isNetwork
                          ? colors.warningBorder
                          : colors.errorBorder,
                    ),
                  ),
                  child: Icon(
                    iconData,
                    size: 26,
                    color: isNetwork
                        ? colors.warningForeground
                        : colors.errorForeground,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  resolvedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
