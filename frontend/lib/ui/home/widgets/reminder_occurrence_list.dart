import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/core/ui/reminder_occurrence_card.dart';
import 'package:plant_it/ui/home/view_models/home_viewmodel.dart';

class ReminderOccurrenceList extends StatelessWidget {
  final HomeViewModel viewModel;
  final List<ReminderOccurrence>? items;
  final String? emptyFilterMessage;

  const ReminderOccurrenceList({
    super.key,
    required this.viewModel,
    this.items,
    this.emptyFilterMessage,
  });

  @override
  Widget build(BuildContext context) {
    final L appLocalizations = L.of(context);
    final List<ReminderOccurrence> list = items ?? viewModel.reminderOccurrences;

    if (viewModel.reminderOccurrences.isEmpty) {
      return Column(
        children: [
          Text(
            appLocalizations.noReminder,
            style: Theme.of(context).textTheme.bodyLarge!,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.push(Routes.reminder),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              elevation: 0,
            ),
            child: Text(appLocalizations.createReminder),
          ),
        ],
      );
    }

    if (list.isEmpty) {
      final ColorScheme scheme = Theme.of(context).colorScheme;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant, width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(LucideIcons.leaf, size: 20, color: scheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                emptyFilterMessage ?? '当前筛选下没有待浇水的植物',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < list.length; i++) ...[
          ReminderOccurrenceCard(
            reminderOccurrence: list[i],
            createEvent: viewModel.createEventFromReminder,
            plantAvatarBase64: viewModel.imagesBase64[list[i].plant.id],
          ),
          if (i < list.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}
