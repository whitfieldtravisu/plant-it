import 'dart:convert';

import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/data/repository/image_repository.dart';
import 'package:plant_it/database/database.dart' hide Image;
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/utils/common.dart';
import 'package:plant_it/utils/icons.dart';
import 'package:provider/provider.dart';

class ReminderOccurrenceCard extends StatelessWidget {
  final ReminderOccurrence reminderOccurrence;
  final Command<ReminderOccurrence, void> createEvent;
  final String? plantAvatarBase64;

  const ReminderOccurrenceCard({
    super.key,
    required this.reminderOccurrence,
    required this.createEvent,
    this.plantAvatarBase64,
  });

  double _estimateTotalDays(Reminder r) {
    switch (r.frequencyUnit) {
      case FrequencyUnit.days:
        return r.frequencyQuantity.toDouble().clamp(1, 365);
      case FrequencyUnit.weeks:
        return (r.frequencyQuantity * 7).toDouble().clamp(1, 365);
      case FrequencyUnit.months:
        return (r.frequencyQuantity * 30).toDouble().clamp(1, 365);
      case FrequencyUnit.years:
        return (r.frequencyQuantity * 365).toDouble().clamp(1, 3650);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final double totalDays = _estimateTotalDays(reminderOccurrence.reminder);
    final int dayDiff = calendarDayDiff(reminderOccurrence.nextOccurrence);
    final double moistureRatio =
        (dayDiff <= 0 ? 0.08 : (dayDiff / totalDays)).clamp(0.08, 1.0);

    Color urgencyColor;
    if (dayDiff <= 0) {
      urgencyColor = const Color(0xFFC0392B);
    } else if (moistureRatio <= 0.30 || dayDiff <= 2) {
      urgencyColor = const Color(0xFFD97706);
    } else {
      urgencyColor = scheme.primary;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () =>
            context.push(Routes.reminderWithId(reminderOccurrence.reminder.id)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                      color: Color(0x121B3B2B),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _PlantEventAvatar(
                    plantId: reminderOccurrence.plant.id,
                    speciesId: reminderOccurrence.plant.species,
                    eventType: reminderOccurrence.eventType,
                    cachedBase64: plantAvatarBase64,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminderOccurrence.plant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Text(
                              timeDiffStr(reminderOccurrence.nextOccurrence,
                                  L.of(context)),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: urgencyColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              ' · ',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                            Flexible(
                              child: Text(
                                L.of(context).frequencyEvery(
                                      reminderOccurrence
                                          .reminder.frequencyQuantity,
                                      reminderOccurrence
                                          .reminder.frequencyUnit.name,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await createEvent.executeWithFuture(reminderOccurrence);
                      if (!context.mounted) return;
                      if (createEvent.results.value.hasError) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                createEvent.results.value.error.toString()),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                '已完成「${reminderOccurrence.plant.name}」${reminderOccurrence.eventType.name} ✓'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(LucideIcons.check, size: 15),
                    label: const Text(
                      '打卡',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: moistureRatio,
                  minHeight: 4.5,
                  backgroundColor: urgencyColor.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(urgencyColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlantEventAvatar extends StatefulWidget {
  final int plantId;
  final int speciesId;
  final EventType eventType;
  final String? cachedBase64;

  const _PlantEventAvatar({
    required this.plantId,
    required this.speciesId,
    required this.eventType,
    this.cachedBase64,
  });

  @override
  State<_PlantEventAvatar> createState() => _PlantEventAvatarState();
}

class _PlantEventAvatarState extends State<_PlantEventAvatar> {
  String? _loadedBase64;

  @override
  void initState() {
    super.initState();
    if (widget.cachedBase64 == null) {
      _loadAvatar();
    }
  }

  Future<void> _loadAvatar() async {
    try {
      final repo = context.read<ImageRepository>();
      final plantImg = await repo.getSpecifiedAvatarForPlantBase64(widget.plantId);
      if (plantImg != null && plantImg.isSuccess() && plantImg.getOrThrow().isNotEmpty) {
        if (mounted) setState(() => _loadedBase64 = plantImg.getOrThrow());
        return;
      }
      final speciesImg = await repo.getSpeciesImageBase64(widget.speciesId);
      if (speciesImg != null && speciesImg.isSuccess() && speciesImg.getOrThrow().isNotEmpty) {
        if (mounted) setState(() => _loadedBase64 = speciesImg.getOrThrow());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final String? b64 = widget.cachedBase64 ?? _loadedBase64;
    final Color badgeColor = hexToColor(widget.eventType.color);
    final Color surface = Theme.of(context).colorScheme.surfaceContainerLow;

    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x16000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: b64 != null && b64.isNotEmpty
                  ? Image.memory(
                      base64Decode(b64),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    )
                  : Container(
                      color: badgeColor.withValues(alpha: 0.14),
                      child: Icon(
                        appIcons[widget.eventType.icon] ?? LucideIcons.droplets,
                        size: 22,
                        color: badgeColor,
                      ),
                    ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
                border: Border.all(color: surface, width: 2),
              ),
              child: Icon(
                appIcons[widget.eventType.icon] ?? LucideIcons.droplets,
                size: 11,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
