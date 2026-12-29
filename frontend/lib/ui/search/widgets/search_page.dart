import 'dart:async';

import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/domain/models/species_searcher_result.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/ui/search/view_models/search_viewmodel.dart';
import 'package:plant_it/ui/search/widgets/empty_search.dart';
import 'package:plant_it/ui/search/widgets/species_card.dart';
import 'package:plant_it/utils/stream_code.dart';
import 'package:provider/provider.dart';

enum _DiscoverHabitFilter { all, frequent, drought, highLight, shade }

class SearchPage extends StatefulWidget {
  final SearchViewModel viewModel;
  final StreamController<StreamCode> streamController;

  const SearchPage({
    super.key,
    required this.viewModel,
    required this.streamController,
  });

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  _DiscoverHabitFilter _habitFilter = _DiscoverHabitFilter.all;
  Map<int, SpeciesMetaInfo> _metaCache = {};

  @override
  void initState() {
    super.initState();
    _refreshMetaCache();
    _searchController.addListener(() {
      if (_searchController.text.isEmpty) {
        widget.viewModel.search.execute(
          Query(term: "", offset: 0, limit: 50),
        );
      }
    });
    widget.streamController.stream.listen((_) {
      _refreshMetaCache();
      widget.viewModel.search.execute(
        Query(term: "", offset: 0, limit: 50),
      );
    });
  }

  Future<void> _refreshMetaCache() async {
    try {
      final db = context.read<AppDatabase>();
      final cares = await db.select(db.speciesCare).get();
      final plants = await db.select(db.plants).get();
      final reminders = await db.select(db.reminders).get();

      final Map<int, int> plantToDays = {};
      for (final r in reminders) {
        if (r.frequencyUnit == FrequencyUnit.days) {
          plantToDays.putIfAbsent(r.plant, () => r.frequencyQuantity);
        }
      }
      final Map<int, int> speciesToDays = {};
      for (final p in plants) {
        final d = plantToDays[p.id];
        if (d != null) {
          speciesToDays.putIfAbsent(p.species, () => d);
        }
      }
      final Map<int, int?> speciesToLight = {};
      for (final c in cares) {
        speciesToLight[c.species] = c.light;
      }

      final Set<int> allIds = {...speciesToDays.keys, ...speciesToLight.keys};
      final Map<int, SpeciesMetaInfo> next = {};
      for (final sid in allIds) {
        next[sid] = SpeciesMetaInfo(
          light: speciesToLight[sid],
          wateringDays: speciesToDays[sid],
        );
      }
      if (mounted) setState(() => _metaCache = next);
    } catch (_) {}
  }

  void _onSearchSubmitted(String value) {
    if (value.isNotEmpty) {
      widget.viewModel.search.execute(
        Query(term: value, offset: 0, limit: 50),
      );
    }
  }

  bool _matchesHabit(SpeciesSearcherPartialResult item) {
    if (_habitFilter == _DiscoverHabitFilter.all) return true;
    final comp = item.speciesCompanion;
    if (!comp.id.present) return false;
    final meta = _metaCache[comp.id.value];
    if (meta == null) return false;

    switch (_habitFilter) {
      case _DiscoverHabitFilter.all:
        return true;
      case _DiscoverHabitFilter.frequent:
        return meta.wateringDays != null && meta.wateringDays! <= 7;
      case _DiscoverHabitFilter.drought:
        return meta.wateringDays != null && meta.wateringDays! >= 14;
      case _DiscoverHabitFilter.highLight:
        return meta.light != null && meta.light! >= 8;
      case _DiscoverHabitFilter.shade:
        return meta.light != null && meta.light! <= 6;
    }
  }

  Widget _buildFilterBar(BuildContext context, int totalCount) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<({_DiscoverHabitFilter f, String label})> chips = [
      (f: _DiscoverHabitFilter.all, label: '全部 $totalCount'),
      (f: _DiscoverHabitFilter.frequent, label: '💧 勤浇 ≤7天'),
      (f: _DiscoverHabitFilter.drought, label: '🌵 耐旱 ≥14天'),
      (f: _DiscoverHabitFilter.highLight, label: '☀️ 喜强光'),
      (f: _DiscoverHabitFilter.shade, label: '🌿 散射光'),
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = chips[index];
          final bool selected = _habitFilter == item.f;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _habitFilter = item.f);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? scheme.primary : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  item.label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: true,
      bottom: true,
      child: ValueListenableBuilder<CommandResult<Query?, void>>(
          valueListenable: widget.viewModel.search.results,
          builder: (context, command, _) {
            if (command.isExecuting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (command.hasError) {
              return ErrorIndicator(
                title: L.of(context).errorWithMessage(command.error.toString()),
                label: L.of(context).tryAgain,
                onPressed: widget.viewModel.search.execute,
              );
            }

            final allResults = widget.viewModel.result;
            final filteredResults =
                allResults.where(_matchesHabit).toList(growable: false);

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: SearchBar(
                        controller: _searchController,
                        hintText: L.of(context).searchGreenFriends,
                        leading: Icon(Icons.search, color: scheme.primary),
                        padding: const WidgetStatePropertyAll<EdgeInsets>(
                          EdgeInsets.symmetric(horizontal: 16.0),
                        ),
                        onSubmitted: _onSearchSubmitted,
                        trailing: [
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                              },
                            ),
                          IconButton(
                            icon: const Icon(LucideIcons.plus),
                            onPressed: () => context.push(
                              Routes.species,
                              extra: _searchController.text,
                            ),
                          ),
                        ]),
                  ),
                  if (allResults.isNotEmpty) ...[
                    _buildFilterBar(context, allResults.length),
                    const SizedBox(height: 6),
                  ],
                  if (allResults.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height - 300,
                        child: Center(
                          child: EmptySearch(
                              searchedSpecies: _searchController.text),
                        ),
                      ),
                    )
                  else if (filteredResults.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          '该习性分类下暂无匹配植物',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    ...List.generate(filteredResults.length, (index) {
                      SpeciesSearcherPartialResult species =
                          filteredResults[index];
                      dynamic idOrExternal =
                          species.speciesCompanion.dataSource.value ==
                                  SpeciesDataSource.custom
                              ? species.speciesCompanion.id.value
                              : species;
                      final int? sid = species.speciesCompanion.id.present
                          ? species.speciesCompanion.id.value
                          : null;
                      return GestureDetector(
                        onTap: () => context.push(
                            Routes.speciesWithIdOrExternal,
                            extra: idOrExternal),
                        child: SpeciesCard(
                          key: ValueKey('sp_${sid ?? index}'),
                          speciesSearcherResult: species,
                          viewModel: widget.viewModel,
                          cachedMeta: sid != null ? _metaCache[sid] : null,
                        ),
                      );
                    }),
                ],
              ),
            );
          }),
    );
  }
}
