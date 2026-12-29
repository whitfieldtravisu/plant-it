import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/calendar/view_models/calendar_viewmodel.dart';
import 'package:plant_it/ui/core/ui/event_card.dart';
import 'package:plant_it/ui/core/ui/reminder_occurrence_card.dart';
import 'package:result_dart/result_dart.dart';

class ActivityList extends StatefulWidget {
  final CalendarViewModel viewModel;
  final DateTime day;

  const ActivityList({
    super.key,
    required this.viewModel,
    required this.day,
  });

  @override
  State<ActivityList> createState() => _ActivityListState();
}

class _ActivityListState extends State<ActivityList> {
  final List<dynamic> _activityForDay = [];

  @override
  void initState() {
    super.initState();
    _activityForDay.addAll(
        widget.viewModel.reminderOccurrencesForMonth[widget.day.day] ?? []);
    _activityForDay
        .addAll(widget.viewModel.eventsForMonth[widget.day.day] ?? []);
  }

  List<ReminderOccurrence> _getUpcomingInMonth() {
    final List<ReminderOccurrence> upcoming = [];
    final Set<String> seen = {};
    final sortedDays =
        widget.viewModel.reminderOccurrencesForMonth.keys.toList()..sort();
    for (final int d in sortedDays) {
      if (d < widget.day.day) continue;
      for (final ro in widget.viewModel.reminderOccurrencesForMonth[d] ?? []) {
        final key = '${ro.plant.id}_${ro.reminder.type}';
        if (seen.add(key)) {
          upcoming.add(ro);
          if (upcoming.length >= 4) return upcoming;
        }
      }
    }
    return upcoming;
  }

  void removeEvent(Event event) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L.of(context).confirmDelete),
        content: Text(L.of(context).areYouSureYouWantToDeleteThisEvent),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text(L.of(context).cancel),
          ),
          TextButton(
            onPressed: () async {
              Result<void> deleteResult =
                  await widget.viewModel.deleteEvent(event);
              if (deleteResult.isError()) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(deleteResult.exceptionOrNull().toString()),
                  ),
                );
                return;
              }
              _activityForDay
                  .removeWhere((a) => a is Event && (a).id == event.id);
              widget.viewModel.filter.execute();
              setState(() {});
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(L.of(context).eventDeleted),
                ),
              );
              context.pop();
            },
            child: Text(L.of(context).delete),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String dayLabel = '${widget.day.month}月${widget.day.day}日';

    if (_activityForDay.isEmpty) {
      final List<ReminderOccurrence> upcoming = _getUpcomingInMonth();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant, width: 1),
                boxShadow: isDark
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x0B1B3B2B),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      LucideIcons.leaf,
                      size: 22,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$dayLabel · 暂无养护安排',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '植物水分充足，安心欣赏窗台绿意吧',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                '本月接下来待办',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              for (int i = 0; i < upcoming.length; i++) ...[
                ReminderOccurrenceCard(
                  reminderOccurrence: upcoming[i],
                  createEvent: widget.viewModel.createEventFromReminder,
                ),
                if (i < upcoming.length - 1) const SizedBox(height: 10),
              ],
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Text(
              '$dayLabel 养护安排（${_activityForDay.length} 项）',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          for (int i = 0; i < _activityForDay.length; i++) ...[
            if (_activityForDay[i] is Event)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: scheme.outlineVariant, width: 1),
                ),
                child: EventCard(
                  event: _activityForDay[i] as Event,
                  eventType: widget
                      .viewModel.eventTypes[(_activityForDay[i] as Event).type]!,
                  plant: widget
                      .viewModel.plants[(_activityForDay[i] as Event).plant]!,
                  removeEvent: removeEvent,
                ),
              )
            else
              ReminderOccurrenceCard(
                reminderOccurrence: _activityForDay[i] as ReminderOccurrence,
                createEvent: widget.viewModel.createEventFromReminder,
              ),
            if (i < _activityForDay.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
