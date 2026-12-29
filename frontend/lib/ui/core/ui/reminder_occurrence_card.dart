import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/utils/common.dart';
import 'package:plant_it/utils/icons.dart';

class ReminderOccurrenceCard extends StatelessWidget {
  final ReminderOccurrence reminderOccurrence;
  final Command<ReminderOccurrence, void> createEvent;

  const ReminderOccurrenceCard({
    super.key,
    required this.reminderOccurrence,
    required this.createEvent,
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

    final DateTime now = DateTime.now();
    final double totalDays = _estimateTotalDays(reminderOccurrence.reminder);
    final double remainingHours =
        reminderOccurrence.nextOccurrence.difference(now).inHours.toDouble();
    final double remainingDays = remainingHours / 24.0;
    // 剩余水分比例：刚浇完接近 1.0，越接近到期越低，到期或逾期接近 0.08
    final double moistureRatio = (remainingDays / totalDays).clamp(0.08, 1.0);

    Color urgencyColor;
    if (remainingDays <= 0.5) {
      urgencyColor = const Color(0xFFC0392B); // 今日/逾期
    } else if (moistureRatio <= 0.30 || remainingDays <= 2) {
      urgencyColor = const Color(0xFFD97706); // 即将到期
    } else {
      urgencyColor = scheme.primary; // 水分充足
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () =>
            context.push(Routes.reminderWithId(reminderOccurrence.reminder.id)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outlineVariant, width: 1),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0D1B3B2B),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _EventTypeAvatar(eventType: reminderOccurrence.eventType),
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

class _EventTypeAvatar extends StatelessWidget {
  final EventType eventType;
  final double size = 44;

  const _EventTypeAvatar({required this.eventType});

  @override
  Widget build(BuildContext context) {
    final Color base = hexToColor(eventType.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: base.withValues(alpha: 0.30), width: 1),
      ),
      child: Icon(
        appIcons[eventType.icon] ?? LucideIcons.droplets,
        size: 22,
        color: base,
      ),
    );
  }
}
