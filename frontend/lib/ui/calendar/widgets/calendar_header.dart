import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/ui/calendar/view_models/calendar_viewmodel.dart';

class CalendarHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onGoToday;
  final bool showTodayButton;
  final bool isFilterActive;
  final CalendarViewModel viewModel;
  final VoidCallback goToFilter;

  const CalendarHeader({
    super.key,
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.onGoToday,
    this.showTodayButton = false,
    required this.isFilterActive,
    required this.viewModel,
    required this.goToFilter,
  });

  @override
  Widget build(BuildContext context) {
    final String formattedMonth = '${month.year}年${month.month}月';
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        IconButton(
          onPressed: onPreviousMonth,
          icon: Icon(LucideIcons.chevron_left, color: scheme.onSurface),
        ),
        Expanded(
          child: Center(
            child: Text(
              formattedMonth,
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
            ),
          ),
        ),
        IconButton(
          onPressed: onNextMonth,
          icon: Icon(LucideIcons.chevron_right, color: scheme.onSurface),
        ),
        if (showTodayButton && onGoToday != null)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onGoToday,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '今',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          ),
        Stack(
          children: [
            IconButton(
              onPressed: goToFilter,
              icon: Icon(LucideIcons.filter, size: 20, color: scheme.onSurface),
            ),
            if (isFilterActive)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
