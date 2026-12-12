import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import '../core/i18n.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models.dart';

bool isEmojiIcon(String icon) {
  return icon.runes.any(
    (rune) =>
        (rune >= 0x1F000 && rune <= 0x1FAFF) ||
        (rune >= 0x2600 && rune <= 0x27BF),
  );
}

IconData iconForName(String name) {
  const icons = <String, IconData>{
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'payments': Icons.payments_rounded,
    'category': Icons.category_rounded,
    'home': Icons.home_rounded,
    'school': Icons.school_rounded,
    'health_and_safety': Icons.health_and_safety_rounded,
    'sports_esports': Icons.sports_esports_rounded,
    'flight': Icons.flight_rounded,
    'pets': Icons.pets_rounded,
    'savings': Icons.savings_rounded,
    'work': Icons.work_rounded,
    'coffee': Icons.local_cafe_rounded,
    'fitness': Icons.fitness_center_rounded,
    'phone': Icons.smartphone_rounded,
    'wifi': Icons.wifi_rounded,
    'gift': Icons.card_giftcard_rounded,
    'child': Icons.child_care_rounded,
    'brush': Icons.brush_rounded,
    'movie': Icons.movie_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'medical': Icons.medical_services_rounded,
    'water_drop': Icons.water_drop_rounded,
    'electric_bolt': Icons.electric_bolt_rounded,
  };
  return icons[name] ?? Icons.category_rounded;
}

Color colorForToken(BuildContext context, String token) {
  final scheme = Theme.of(context).colorScheme;
  switch (token) {
    case 'secondary':
      return scheme.tertiary;
    case 'success':
      return successColor(context);
    case 'warning':
      return warningColor(context);
    default:
      return scheme.primary;
  }
}

String colorTokenLabel(String token) {
  switch (token) {
    case 'secondary':
      return 'Biru muda';
    case 'success':
      return 'Hijau';
    case 'warning':
      return 'Oranye';
    default:
      return 'Biru';
  }
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Card(
      color: color,
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: card,
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  final CategoryRecord? category;
  final String icon;
  final String color;
  final double size;

  const CategoryAvatar({
    super.key,
    this.category,
    this.icon = 'category',
    this.color = 'primary',
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final tint = colorForToken(context, category?.color ?? color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: isEmojiIcon(category?.icon ?? icon)
          ? Center(
              child: Text(
                category?.icon ?? icon,
                style: TextStyle(fontSize: size * 0.48),
              ),
            )
          : Icon(
              iconForName(category?.icon ?? icon),
              color: tint,
              size: size * 0.52,
            ),
    );
  }
}

class MoneyText extends StatelessWidget {
  final int amount;
  final bool signed;
  final bool income;
  final TextStyle? style;

  const MoneyText({
    super.key,
    required this.amount,
    this.signed = false,
    this.income = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = rupiah(amount);
    final text = signed ? (income ? '+$value' : '-$value') : value;
    return Text(
      text,
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        fontWeight: FontWeight.w800,
        color: signed
            ? (income ? successColor(context) : theme.colorScheme.error)
            : style?.color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.primary.withValues(alpha: 0.55)),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const ErrorBanner({super.key, required this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: Icon(Icons.close_rounded, color: scheme.onErrorContainer),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}

class MonthSelector extends StatelessWidget {
  final String month;
  final int fiscalStartDay;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool compact;

  const MonthSelector({
    super.key,
    required this.month,
    required this.fiscalStartDay,
    this.onPrevious,
    this.onNext,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final range = periodRangeLabel(month, fiscalStartDay);
    return Row(
      children: [
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: tr('Periode sebelumnya'),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                monthLabel(month),
                textAlign: TextAlign.center,
                style: (compact ? theme.textTheme.titleMedium : theme.textTheme.titleLarge)
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (range != monthLabel(month))
                Text(
                  range,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: tr('Periode berikutnya'),
        ),
      ],
    );
  }
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color color;
  final double height;

  const ProgressLine({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: color.withValues(alpha: 0.13),
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

class ListRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ListRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: leading,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: trailing,
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}
