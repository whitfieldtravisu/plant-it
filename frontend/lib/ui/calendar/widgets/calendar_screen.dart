import 'dart:async';

import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/calendar/view_models/calendar_viewmodel.dart';
import 'package:plant_it/ui/calendar/widgets/calendar_header.dart';
import 'package:plant_it/ui/calendar/widgets/event_and_reminder_occurrences_list.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/utils/stream_code.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarScreen extends StatefulWidget {
  final CalendarViewModel viewModel;
  final StreamController<StreamCode> streamController;

  const CalendarScreen({
    super.key,
    required this.viewModel,
    required this.streamController,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    widget.streamController.stream.listen((c) {
      List<StreamCode> eventsThatTriggerUpdate = [
        StreamCode.insertEvent,
        StreamCode.editEvent,
        StreamCode.deletePlant,
        StreamCode.deleteEvent,
        StreamCode.insertReminder,
        StreamCode.deleteReminder,
        StreamCode.editReminder,
      ];
      if (eventsThatTriggerUpdate.contains(c)) {
        widget.viewModel.load.execute();
      }
    });
  }

  Future<void> _jumpToDate(DateTime target) async {
    final DateTime targetDay = DateTime(target.year, target.month, target.day);
    if (targetDay.year != _focusedDay.year ||
        targetDay.month != _focusedDay.month) {
      await widget.viewModel.loadForMonth.executeWithFuture(targetDay);
    }
    if (!mounted) return;
    setState(() {
      _selectedDay = targetDay;
      _focusedDay = targetDay;
    });
  }

  Widget _buildLegendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final DateTime now = DateTime.now();
    final bool isNotToday = !isSameDay(_selectedDay, now) ||
        _focusedDay.year != now.year ||
        _focusedDay.month != now.month;

    return SafeArea(
      top: true,
      bottom: true,
      child: ValueListenableBuilder<CommandResult<void, void>>(
          valueListenable: widget.viewModel.filter.results,
          builder: (context, command, _) {
            if (command.isExecuting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (command.hasError) {
              return ErrorIndicator(
                title: L.of(context).errorWithMessage(command.error.toString()),
                label: L.of(context).tryAgain,
                onPressed: widget.viewModel.load.execute,
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(22),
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
                                color: Color(0x131B3B2B),
                                blurRadius: 18,
                                offset: Offset(0, 7),
                              ),
                            ],
                    ),
                    child: Column(
                      children: [
                        CalendarHeader(
                          goToFilter: () async {
                            CalendarViewModel filteredViewModel =
                                await context.push(Routes.activityFilter,
                                        extra: widget.viewModel)
                                    as CalendarViewModel;
                            if (!context.mounted) return;
                            context.go(Routes.home, extra: filteredViewModel);
                          },
                          month: _focusedDay,
                          showTodayButton: isNotToday,
                          onGoToday: () => _jumpToDate(DateTime.now()),
                          onPreviousMonth: () async {
                            final prev = DateTime(
                                _focusedDay.year, _focusedDay.month - 1, 1);
                            await widget.viewModel.loadForMonth
                                .executeWithFuture(prev);
                            if (!mounted) return;
                            setState(() {
                              _focusedDay = prev;
                            });
                          },
                          onNextMonth: () async {
                            final next = DateTime(
                                _focusedDay.year, _focusedDay.month + 1, 1);
                            await widget.viewModel.loadForMonth
                                .executeWithFuture(next);
                            if (!mounted) return;
                            setState(() {
                              _focusedDay = next;
                            });
                          },
                          viewModel: widget.viewModel,
                          isFilterActive: widget.viewModel.filterActive,
                        ),
                        const SizedBox(height: 4),
                        TableCalendar(
                          firstDay: DateTime.utc(2000, 1, 1),
                          lastDay: DateTime.utc(2100, 1, 1),
                          focusedDay: _focusedDay,
                          startingDayOfWeek: StartingDayOfWeek.monday,
                          daysOfWeekHeight: 28,
                          selectedDayPredicate: (day) {
                            return isSameDay(_selectedDay, day);
                          },
                          onDaySelected: (selected, focused) {
                            setState(() {
                              _selectedDay = selected;
                              _focusedDay = focused;
                            });
                          },
                          onPageChanged: (focusedDay) async {
                            await widget.viewModel.loadForMonth
                                .executeWithFuture(focusedDay);
                            if (!mounted) return;
                            setState(() {
                              _focusedDay = focusedDay;
                            });
                          },
                          calendarFormat: _calendarFormat,
                          onFormatChanged: (format) {
                            setState(() {
                              _calendarFormat = format;
                            });
                          },
                          eventLoader: (day) {
                            if (day.month != _focusedDay.month ||
                                day.year != _focusedDay.year) {
                              return [];
                            }
                            bool dayHasEvents =
                                (widget.viewModel.eventsForMonth[day.day] ?? [])
                                    .isNotEmpty;
                            bool dayHasReminderOccurrences = (widget.viewModel
                                        .reminderOccurrencesForMonth[day.day] ??
                                    [])
                                .isNotEmpty;
                            if (dayHasEvents && dayHasReminderOccurrences) {
                              return [1, 2];
                            } else if (dayHasEvents) {
                              return [1];
                            } else if (dayHasReminderOccurrences) {
                              return [2];
                            }
                            return [];
                          },
                          calendarBuilders: CalendarBuilders(
                            dowBuilder: (context, day) {
                              const List<String> labels = [
                                '一',
                                '二',
                                '三',
                                '四',
                                '五',
                                '六',
                                '日'
                              ];
                              final bool isWeekend =
                                  day.weekday == DateTime.saturday ||
                                      day.weekday == DateTime.sunday;
                              return Center(
                                child: Text(
                                  labels[day.weekday - 1],
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: isWeekend
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                      ),
                                ),
                              );
                            },
                            markerBuilder: (context, day, events) {
                              if (events.isEmpty) return null;
                              List<Widget> markers = [];
                              if (events.contains(1)) {
                                markers.add(Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 1.5),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ));
                              }
                              if (events.contains(2)) {
                                markers.add(Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 1.5),
                                  decoration: BoxDecoration(
                                    color: scheme.tertiary,
                                    shape: BoxShape.circle,
                                  ),
                                ));
                              }
                              return Positioned(
                                bottom: 5,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: markers,
                                ),
                              );
                            },
                          ),
                          availableCalendarFormats: const {
                            CalendarFormat.month: 'Month'
                          },
                          calendarStyle: CalendarStyle(
                            todayDecoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                            todayTextStyle: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                            selectedDecoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                            selectedTextStyle: TextStyle(
                              color: scheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          headerVisible: false,
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          indent: 12,
                          endIndent: 12,
                          color: scheme.outlineVariant,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildLegendDot(context, scheme.primary, '已完成记录'),
                            const SizedBox(width: 20),
                            _buildLegendDot(context, scheme.tertiary, '预计浇水提醒'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ActivityList(
                    key: ValueKey(
                        '${_selectedDay.year}-${_selectedDay.month}-${_selectedDay.day}-${widget.viewModel.reminderOccurrencesForMonth.length}-${widget.viewModel.eventsForMonth.length}'),
                    viewModel: widget.viewModel,
                    day: _selectedDay,
                    onJumpToDate: _jumpToDate,
                  ),
                ],
              ),
            );
          }),
    );
  }
}
