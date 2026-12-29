import 'dart:async';

import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/ui/home/view_models/home_viewmodel.dart';
import 'package:plant_it/ui/home/widgets/carousel.dart';
import 'package:plant_it/ui/home/widgets/homescreen_empty_data.dart';
import 'package:plant_it/ui/home/widgets/reminder_occurrence_list.dart';
import 'package:plant_it/utils/stream_code.dart';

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

  @override
  void initState() {
    super.initState();
    widget.streamController.stream.listen((_) {
      widget.viewModel.load.execute();
    });
  }

  Widget _buildOverviewStrip(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final DateTime soonEnd = todayEnd.add(const Duration(days: 3));

    final int totalPlants = widget.viewModel.plants.length;
    int dueToday = 0;
    int dueSoon = 0;

    for (final ro in widget.viewModel.reminderOccurrences) {
      if (!ro.nextOccurrence.isAfter(todayEnd)) {
        dueToday++;
      } else if (!ro.nextOccurrence.isAfter(soonEnd)) {
        dueSoon++;
      }
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardBg = Theme.of(context).colorScheme.surfaceContainerLow;
    final Color borderColor = Theme.of(context).colorScheme.outlineVariant;

    Widget statTile({
      required IconData icon,
      required Color accent,
      required String label,
      required String value,
      required String unit,
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0D1B3B2B),
                      blurRadius: 10,
                      offset: Offset(0, 4),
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
                    child: Icon(icon, size: 14, color: accent),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontWeight: FontWeight.w500,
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
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Row(
        children: [
          statTile(
            icon: LucideIcons.sprout,
            accent: Theme.of(context).colorScheme.primary,
            label: '我的盆栽',
            value: '$totalPlants',
            unit: '盆',
          ),
          const SizedBox(width: 10),
          statTile(
            icon: LucideIcons.droplets,
            accent: dueToday > 0
                ? const Color(0xFFC0392B)
                : Theme.of(context).colorScheme.primary,
            label: '今日应浇',
            value: '$dueToday',
            unit: dueToday > 0 ? '盆' : '充足',
          ),
          const SizedBox(width: 10),
          statTile(
            icon: LucideIcons.clock,
            accent: dueSoon > 0
                ? const Color(0xFFD97706)
                : Theme.of(context).colorScheme.secondary,
            label: '3日内待浇',
            value: '$dueSoon',
            unit: '盆',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: L.of(context).searchYourPlants,
                    leading: Icon(
                      Icons.search,
                      color: Theme.of(context).colorScheme.primary,
                    ),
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
                          Text(
                            '按紧迫度排序',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ReminderOccurrenceList(viewModel: widget.viewModel),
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
