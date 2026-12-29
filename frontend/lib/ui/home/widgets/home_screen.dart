import 'dart:async';

import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/ui/home/view_models/home_viewmodel.dart';
import 'package:plant_it/ui/home/widgets/carousel.dart';
import 'package:plant_it/ui/home/widgets/homescreen_empty_data.dart';
import 'package:plant_it/ui/home/widgets/reminder_occurrence_list.dart';
import 'package:plant_it/utils/common.dart';
import 'package:plant_it/utils/stream_code.dart';

enum _HomeStatFilter { all, today, week }

class HomeScreen extends StatefulWidget {
  final HomeViewModel viewModel;
  final StreamController<StreamCode> streamController;

  const HomeScreen({
    super.key,
    required this.viewModel,
    required this.streamController,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _filter = '';
  _HomeStatFilter _statFilter = _HomeStatFilter.all;

  @override
  void initState() {
    super.initState();
    widget.streamController.stream.listen((_) {
      widget.viewModel.load.execute();
    });
  }

  List<ReminderOccurrence> _filteredReminders() {
    final all = widget.viewModel.reminderOccurrences;
    switch (_statFilter) {
      case _HomeStatFilter.all:
        return all;
      case _HomeStatFilter.today:
        return all.where((ro) => calendarDayDiff(ro.nextOccurrence) <= 0).toList();
      case _HomeStatFilter.week:
        return all.where((ro) => calendarDayDiff(ro.nextOccurrence) <= 7).toList();
    }
  }

  String _emptyFilterHint() {
    switch (_statFilter) {
      case _HomeStatFilter.today:
        return '今天所有盆栽水分都很充足，无需浇水';
      case _HomeStatFilter.week:
        return '未来 7 天内暂无需要浇水的盆栽';
      case _HomeStatFilter.all:
        return '暂无待办提醒';
    }
  }

  Widget _buildOverviewStrip(BuildContext context) {
    final int totalPlants = widget.viewModel.plants.length;
    int dueToday = 0;
    int dueWeek = 0;

    for (final ro in widget.viewModel.reminderOccurrences) {
      final int diff = calendarDayDiff(ro.nextOccurrence);
      if (diff <= 0) {
        dueToday++;
      }
      if (diff <= 7) {
        dueWeek++;
      }
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    Widget statTile({
      required _HomeStatFilter target,
      required IconData icon,
      required Color accent,
      required String label,
      required String value,
      required String unit,
    }) {
      final bool selected = _statFilter == target;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _statFilter =
                  selected && target != _HomeStatFilter.all ? _HomeStatFilter.all : target;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: isDark ? 0.22 : 0.08)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? accent : scheme.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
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
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 13, color: accent),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: selected
                                  ? accent
                                  : scheme.onSurfaceVariant,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      unit,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Row(
        children: [
          statTile(
            target: _HomeStatFilter.all,
            icon: LucideIcons.sprout,
            accent: scheme.primary,
            label: '我的盆栽',
            value: '$totalPlants',
            unit: '盆',
          ),
          const SizedBox(width: 10),
          statTile(
            target: _HomeStatFilter.today,
            icon: LucideIcons.droplets,
            accent: dueToday > 0 ? const Color(0xFFC0392B) : scheme.primary,
            label: '今日应浇',
            value: '$dueToday',
            unit: dueToday > 0 ? '盆' : '充足',
          ),
          const SizedBox(width: 10),
          statTile(
            target: _HomeStatFilter.week,
            icon: LucideIcons.clock,
            accent: dueWeek > 0 ? const Color(0xFFD97706) : scheme.secondary,
            label: '近7日',
            value: '$dueWeek',
            unit: '盆',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: true,
      bottom: true,
      child: ValueListenableBuilder<CommandResult<void, void>>(
        valueListenable: widget.viewModel.load.results,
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

          if (widget.viewModel.plants.isEmpty) {
            return HomeScreenEmptyData();
          }

          final filteredList = _filteredReminders();
          final String filterTag = switch (_statFilter) {
            _HomeStatFilter.all => '按紧迫度排序',
            _HomeStatFilter.today => '仅看今日应浇',
            _HomeStatFilter.week => '仅看近7日待浇',
          };

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: L.of(context).searchYourPlants,
                    leading: Icon(Icons.search, color: scheme.primary),
                    padding: const WidgetStatePropertyAll<EdgeInsets>(
                      EdgeInsets.symmetric(horizontal: 16.0),
                    ),
                    onChanged: (value) {
                      setState(() => _filter = value);
                    },
                    onSubmitted: (value) {
                      setState(() => _filter = value);
                    },
                    trailing: _filter.isEmpty
                        ? null
                        : [
                            IconButton(
                              onPressed: () {
                                setState(() => _filter = '');
                                _searchController.clear();
                              },
                              icon: const Icon(LucideIcons.x),
                            ),
                          ],
                  ),
                ),
                _buildOverviewStrip(context),
                Carousel(
                  viewModel: widget.viewModel,
                  filter: _filter,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            L.of(context).nextActions,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge!
                                .copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 19,
                                ),
                          ),
                          GestureDetector(
                            onTap: _statFilter == _HomeStatFilter.all
                                ? null
                                : () => setState(
                                    () => _statFilter = _HomeStatFilter.all),
                            child: Text(
                              _statFilter == _HomeStatFilter.all
                                  ? filterTag
                                  : '$filterTag · 重置',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: _statFilter == _HomeStatFilter.all
                                        ? scheme.onSurfaceVariant
                                        : scheme.primary,
                                    fontWeight:
                                        _statFilter == _HomeStatFilter.all
                                            ? FontWeight.normal
                                            : FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ReminderOccurrenceList(
                        viewModel: widget.viewModel,
                        items: filteredList,
                        emptyFilterMessage: _emptyFilterHint(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
