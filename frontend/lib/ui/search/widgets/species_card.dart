import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/database/database.dart' as db;
import 'package:plant_it/domain/models/species_searcher_result.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/search/view_models/search_viewmodel.dart';
import 'package:provider/provider.dart';

class _SpeciesMeta {
  final int? light;
  final int? wateringDays;

  const _SpeciesMeta({this.light, this.wateringDays});
}

class SpeciesCard extends StatelessWidget {
  final SearchViewModel viewModel;
  final SpeciesSearcherPartialResult speciesSearcherResult;

  const SpeciesCard({
    super.key,
    required this.speciesSearcherResult,
    required this.viewModel,
  });

  Future<_SpeciesMeta> _loadMeta(BuildContext context) async {
    final comp = speciesSearcherResult.speciesCompanion;
    if (!comp.id.present) return const _SpeciesMeta();
    final int sid = comp.id.value;
    try {
      final database = context.read<db.AppDatabase>();
      final care = await (database.select(database.speciesCare)
            ..where((c) => c.species.equals(sid))
            ..limit(1))
          .getSingleOrNull();

      final plant = await (database.select(database.plants)
            ..where((p) => p.species.equals(sid))
            ..limit(1))
          .getSingleOrNull();

      int? days;
      if (plant != null) {
        final rem = await (database.select(database.reminders)
              ..where((r) => r.plant.equals(plant.id))
              ..limit(1))
            .getSingleOrNull();
        if (rem != null && rem.frequencyUnit == db.FrequencyUnit.days) {
          days = rem.frequencyQuantity;
        }
      }
      return _SpeciesMeta(light: care?.light, wateringDays: days);
    } catch (_) {
      return const _SpeciesMeta();
    }
  }

  String _lightLabel(int light) {
    if (light >= 8) return '喜强光';
    if (light >= 5) return '明亮散射光';
    return '耐阴散射光';
  }

  Widget _metaPill(
      BuildContext context, IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return FutureBuilder(
      future: Future.wait([
        viewModel.getImageBase64(speciesSearcherResult),
        _loadMeta(context),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            height: 136,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant, width: 1),
            ),
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final dynamic imgResult = snapshot.data![0];
        final _SpeciesMeta meta = snapshot.data![1] as _SpeciesMeta;
        final String base64Str = imgResult.getOrThrow() as String;
        final db.SpeciesDataSource source =
            speciesSearcherResult.speciesCompanion.dataSource.value;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.outlineVariant, width: 1),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0F1B3B2B),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: isDark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image(
                    fit: BoxFit.cover,
                    image: base64Str.isEmpty
                        ? const AssetImage("assets/images/generic-plant.jpg")
                        : MemoryImage(base64Decode(base64Str)) as ImageProvider,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            speciesSearcherResult.speciesCompanion.species.value,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            source == db.SpeciesDataSource.custom
                                ? L.of(context).custom
                                : L.of(context).floraCodex,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      speciesSearcherResult
                          .speciesCompanion.scientificName.value,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (meta.wateringDays != null)
                          _metaPill(
                            context,
                            LucideIcons.droplets,
                            '每 ${meta.wateringDays} 天',
                            const Color(0xFF2563EB),
                          ),
                        if (meta.light != null)
                          _metaPill(
                            context,
                            LucideIcons.sun,
                            _lightLabel(meta.light!),
                            const Color(0xFFD97706),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
            ],
          ),
        );
      },
    );
  }
}
