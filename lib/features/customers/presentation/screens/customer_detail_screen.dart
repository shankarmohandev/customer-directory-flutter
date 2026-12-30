import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../data/models/customer.dart';
import '../providers/customer_detail_provider.dart';
import '../widgets/customer_avatar.dart';
import '../widgets/customer_error_view.dart';

/// Displays an editorial, easy-to-scan profile for a selected customer.
class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key});

  static const double _maxContentWidth = 800;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerDetailProvider>();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth >= 640 ? 24.0 : 16.0;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Profile'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () =>
                context.read<ThemeProvider>().toggleTheme(brightness),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 21,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildBody(context, provider, horizontalPadding, screenWidth),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CustomerDetailProvider provider,
    double horizontalPadding,
    double screenWidth,
  ) {
    if (provider.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading customer profile...'),
            ],
          ),
        ),
      );
    }

    if (provider.errorMessage != null || provider.customer == null) {
      return CustomerErrorView(
        message:
            provider.errorMessage ?? 'Unable to load this customer profile.',
        errorType: provider.errorType,
        onRetry: provider.loadCustomer,
      );
    }

    final customer = provider.customer!;
    final isWide = screenWidth >= 680;

    return RefreshIndicator(
      onRefresh: provider.loadCustomer,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          20,
          horizontalPadding,
          36,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileHeroBannerCard(customer: customer),
                const SizedBox(height: 16),
                if (isWide)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ContactSectionCard(customer: customer),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _CompanySectionCard(customer: customer),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _ContactSectionCard(customer: customer),
                  const SizedBox(height: 16),
                  _CompanySectionCard(customer: customer),
                ],
                const SizedBox(height: 16),
                _AddressSectionCard(customer: customer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeroBannerCard extends StatelessWidget {
  const _ProfileHeroBannerCard({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;

    final bannerGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A1B3A), Color(0xFF111118), Color(0xFF0C0C0E)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF), Color(0xFFE0E7FF)],
          );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Stack(
        children: [
          // Soft gradient header band behind the top half of the avatar.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 82,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: bannerGradient,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(
                        alpha: isDark ? 0.72 : 0.85,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      'Customer #${customer.id}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.secondaryText,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 22),
            child: Column(
              children: [
                CustomerAvatar(
                  customer: customer,
                  radius: 44,
                  showRingHalo: true,
                ),
                const SizedBox(height: 14),
                Text(
                  customer.fullName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.45,
                  ),
                ),
                if (customer.jobTitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    customer.jobTitle!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.secondaryText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(
                        alpha: isDark ? 0.3 : 0.18,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.business_rounded,
                        size: 13.5,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          customer.displayCompany,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if ((customer.email?.isNotEmpty ?? false) ||
                    (customer.phone?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (customer.email?.isNotEmpty ?? false)
                        Expanded(
                          child: _QuickCopyButton(
                            icon: Icons.mail_outline_rounded,
                            label: 'Copy email',
                            isPrimary: true,
                            onPressed: () =>
                                _copyText(context, customer.email!, 'Email'),
                          ),
                        ),
                      if ((customer.email?.isNotEmpty ?? false) &&
                          (customer.phone?.isNotEmpty ?? false))
                        const SizedBox(width: 10),
                      if (customer.phone?.isNotEmpty ?? false)
                        Expanded(
                          child: _QuickCopyButton(
                            icon: Icons.phone_outlined,
                            label: 'Copy phone',
                            isPrimary: false,
                            onPressed: () => _copyText(
                              context,
                              customer.phone!,
                              'Phone number',
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCopyButton extends StatelessWidget {
  const _QuickCopyButton({
    required this.icon,
    required this.label,
    required this.isPrimary,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 42),
      child: Material(
        color: isPrimary ? theme.colorScheme.primary : colors.subtleSurface,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: isPrimary ? null : Border.all(color: colors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isPrimary
                      ? theme.colorScheme.onPrimary
                      : colors.primaryText,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 12.5,
                      color: isPrimary
                          ? theme.colorScheme.onPrimary
                          : colors.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactSectionCard extends StatelessWidget {
  const _ContactSectionCard({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    return _DetailSectionCard(
      title: 'Contact Information',
      icon: Icons.contact_mail_outlined,
      rows: [
        _DetailRow(
          icon: Icons.mail_outline_rounded,
          label: 'Email address',
          value: customer.email,
          copyLabel: 'Email',
        ),
        _DetailRow(
          icon: Icons.phone_outlined,
          label: 'Phone number',
          value: customer.phone,
          copyLabel: 'Phone number',
        ),
      ],
    );
  }
}

class _CompanySectionCard extends StatelessWidget {
  const _CompanySectionCard({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    return _DetailSectionCard(
      title: 'Company & Role',
      icon: Icons.work_outline_rounded,
      rows: [
        _DetailRow(
          icon: Icons.business_rounded,
          label: 'Company name',
          value: customer.company?.name,
        ),
        _DetailRow(
          icon: Icons.badge_outlined,
          label: 'Job title',
          value: customer.company?.title,
        ),
      ],
    );
  }
}

class _AddressSectionCard extends StatelessWidget {
  const _AddressSectionCard({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final formatted = customer.address?.formatted;
    final copyValue = formatted?.replaceAll('\n', ', ');

    return _DetailSectionCard(
      title: 'Location & Address',
      icon: Icons.location_on_outlined,
      rows: [
        _DetailRow(
          icon: Icons.home_outlined,
          label: 'Full address',
          value: formatted,
          copyValue: copyValue,
          copyLabel: 'Address',
        ),
      ],
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<_DetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primaryText,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: colors.border),
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Divider(color: colors.border),
              ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyValue,
    this.copyLabel,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? copyValue;
  final String? copyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final hasValue = value != null && value!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.subtleSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
            ),
            child: Icon(icon, size: 17, color: colors.secondaryText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0.6,
                    color: colors.mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasValue ? value! : 'Not provided',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14.5,
                    color: hasValue ? colors.primaryText : colors.mutedText,
                    fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
                    fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (hasValue && copyLabel != null)
            IconButton(
              tooltip: 'Copy $copyLabel',
              icon: Icon(Icons.copy_rounded, size: 17, color: colors.mutedText),
              onPressed: () =>
                  _copyText(context, copyValue ?? value!, copyLabel!),
            ),
        ],
      ),
    );
  }
}

Future<void> _copyText(BuildContext context, String value, String label) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$label copied to clipboard')));
}
