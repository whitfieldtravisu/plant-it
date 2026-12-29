import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/data/repository/reminder_occurrence_repository.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/calendar/view_models/calendar_viewmodel.dart';
import 'package:plant_it/ui/core/ui/event_card.dart';
import 'package:plant_it/ui/core/ui/reminder_occurrence_card.dart';
import 'package:provider/provider.dart';
import 'package:result_dart/result_dart.dart';

class ActivityList extends StatefulWidget {
  final CalendarViewModel viewModel;
  final DateTime day;
  final Future<void> Function(DateTime target)? onJumpToDate;

  const ActivityList({
    super.key,
    required this.viewModel,
    required this.day,
    this.onJumpToDate,
  });

  @override
  State<ActivityList> createState() => _ActivityListState();
}

class _ActivityListState extends State<ActivityList> {
  final List<dynamic> _activityForDay = [];
  List<ReminderOccurrence> _crossMonthUpcoming = [];

  @override
  void initState() {
    super.initState();
    _activityForDay.addAll(
        widget.viewModel.reminderOccurrencesForMonth[widget.day.day] ?? []);
    _activityForDay
        .addAll(widget.viewModel.eventsForMonth[widget.day.day] ?? []);
    if (_activityForDay.isEmpty) {
      _loadCrossMonthUpcoming();
    }
  }

  Future<void> _loadCrossMonthUpcoming() async {
    try {
      final repo = context.read<ReminderOccurrenceRepository>();
      final res = await repo.getNextOccurrences(20);
      if (res.isSuccess()) {
        final List<ReminderOccurrence> deduped = [];
        final Set<String> seen = {};
        for (final ro in res.getOrThrow()) {
          final key = '${ro.plant.id}_${ro.reminder.type}';
          if (seen.add(key)) {
            deduped.add(ro);
            if (deduped.length >= 4) break;
          }
        }
        if (mounted) {
          setState(() => _crossMonthUpcoming = deduped);
        }
      }
    } catch (_) {}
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
      final ReminderOccurrence? nearest =
          _crossMonthUpcoming.isNotEmpty ? _crossMonthUpcoming.first : null;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outlineVariant, width: 1),
                boxShadow: isDark
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x0A1B3B2B),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                        BoxShadow(
                          color: Color(0x101B3B2B),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          LucideIcons.leaf,
                          size: 20,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$dayLabel · 暂无养护安排',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '植物水分充足，安心欣赏窗台绿意吧',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (nearest != null && widget.onJumpToDate != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            widget.onJumpToDate!(nearest.nextOccurrence),
                        icon: const Icon(LucideIcons.calendar_arrow_up,
                            size: 15),
                        label: Text(
                          '跳到下次提醒（${nearest.nextOccurrence.month}月${nearest.nextOccurrence.day}日）',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_crossMonthUpcoming.isNotEmpty) ...[
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(
                  '接下来即将到期',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 10),
              for (int i = 0; i < _crossMonthUpcoming.length; i++) ...[
                ReminderOccurrenceCard(
                  reminderOccurrence: _crossMonthUpcoming[i],
                  createEvent: widget.viewModel.createEventFromReminder,
                ),
                if (i < _crossMonthUpcoming.length - 1)
                  const SizedBox(height: 10),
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
                  borderRadius: BorderRadius.circular(20),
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
