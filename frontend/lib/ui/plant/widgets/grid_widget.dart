import 'package:flutter/material.dart';
import 'package:flutter_carousel_widget/flutter_carousel_widget.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/domain/models/reminder_occurrence.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/plant/view_models/plant_view_model.dart';
import 'package:plant_it/ui/plant/widgets/info_widget.dart';
import 'package:plant_it/utils/common.dart';
import 'package:plant_it/utils/icons.dart';

abstract class InfoGridWidget extends StatefulWidget {
  final SpeciesCareCompanion care;
  final int maxNum;
  final L appLocalizations;

  const InfoGridWidget({
    super.key,
    required this.care,
    required this.maxNum,
    required this.appLocalizations,
  });

  List<InfoWidget> getInfoChildren();

  @override
  State<InfoGridWidget> createState() => _InfoGridWidgetState();
}

class _InfoGridWidgetState extends State<InfoGridWidget> {
  int _pages = 0;

  @override
  void initState() {
    super.initState();
    _pages = (widget.getInfoChildren().length / widget.maxNum).ceil();
  }

  Widget _buildSinglePage(List<Widget>? tiles) {
    return GridView.builder(
      padding: const EdgeInsets.all(0),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.1,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: tiles?.length ?? 0,
      itemBuilder: (context, index) {
        return tiles!.elementAt(index);
      },
    );
  }

  Widget _buildMultiplePages() {
    final List<List<Widget>> pagesList = _chunkWidgets(widget.maxNum);

    final List<Widget> pageWidgets =
        pagesList.map((chunk) => _buildSinglePage(chunk)).toList();

    return FlutterCarousel(
      options: FlutterCarouselOptions(
        showIndicator: true,
        enableInfiniteScroll: false,
        viewportFraction: 1,
        indicatorMargin: 0,
        height: 230,
        slideIndicator: CircularSlideIndicator(
            slideIndicatorOptions: SlideIndicatorOptions(
          currentIndicatorColor: Theme.of(context).colorScheme.primary,
          indicatorBackgroundColor: Colors.grey.withValues(alpha: 0.4),
        )),
      ),
      items: pageWidgets,
    );
  }

  List<List<Widget>> _chunkWidgets(int chunkSize) {
    List<Widget> widgets = widget.getInfoChildren();
    List<List<Widget>> chunks = [];
    for (var i = 0; i < widgets.length; i += chunkSize) {
      final chunk = widgets.sublist(
          i, i + chunkSize > widgets.length ? widgets.length : i + chunkSize);
      chunks.add(chunk);
    }
    return chunks;
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.getInfoChildren();
    _pages = (children.length / widget.maxNum).ceil();
    if (_pages == 0) {
      return const SizedBox();
    }
    if (_pages == 1) {
      return _buildSinglePage(children);
    }
    return _buildMultiplePages();
  }
}

class SpeciesCareInfoGridWidget extends InfoGridWidget {
  const SpeciesCareInfoGridWidget({
    super.key,
    required super.care,
    required super.maxNum,
    required super.appLocalizations,
  });

  @override
  List<InfoWidget> getInfoChildren() {
    List<InfoWidget> result = [];

    if (care.light.present && care.light.value != null) {
      final int light = care.light.value!;
      String sunLightValue = '耐阴散射';
      if (light >= 8) {
        sunLightValue = '喜强光 ($light/10)';
      } else if (light >= 5) {
        sunLightValue = '明亮散射 ($light/10)';
      } else {
        sunLightValue = '柔和散射 ($light/10)';
      }
      result.add(InfoWidget(
        title: appLocalizations.sunlight,
        value: sunLightValue,
        icon: LucideIcons.sun,
        accentColor: const Color(0xFFD97706),
        progress: light / 10.0,
      ));
    }

    if (care.humidity.present && care.humidity.value != null) {
      final int hum = care.humidity.value!;
      result.add(InfoWidget(
        title: appLocalizations.humidity,
        value: "${hum}0%",
        icon: LucideIcons.droplets,
        accentColor: const Color(0xFF2563EB),
        progress: hum / 10.0,
      ));
    }

    String? tempValue;
    final int? tMin = care.tempMin.present ? care.tempMin.value : null;
    final int? tMax = care.tempMax.present ? care.tempMax.value : null;
    if (tMax != null && tMin != null) {
      tempValue = "$tMin ~ $tMax °C";
    } else if (tMax == null && tMin != null) {
      tempValue = "${appLocalizations.min} $tMin °C";
    } else if (tMax != null && tMin == null) {
      tempValue = "${appLocalizations.max} $tMax °C";
    }
    if (tempValue != null) {
      result.add(InfoWidget(
        title: appLocalizations.temperature,
        value: tempValue,
        icon: LucideIcons.thermometer,
        accentColor: const Color(0xFFEA580C),
      ));
    }

    String? phValue;
    final int? pMin = care.phMin.present ? care.phMin.value : null;
    final int? pMax = care.phMax.present ? care.phMax.value : null;
    if (pMax != null && pMin != null) {
      phValue = "$pMin - $pMax";
    } else if (pMax == null && pMin != null) {
      phValue = "${appLocalizations.min} $pMin";
    } else if (pMax != null && pMin == null) {
      phValue = "${appLocalizations.max} $pMax";
    }
    if (phValue != null) {
      result.add(InfoWidget(
        title: appLocalizations.ph,
        value: phValue,
        icon: LucideIcons.test_tube,
        accentColor: const Color(0xFF0D9488),
      ));
    }

    return result;
  }
}

class PlantEventInfoGridWidget extends InfoGridWidget {
  final PlantViewModel viewModel;

  const PlantEventInfoGridWidget({
    super.key,
    required this.viewModel,
    required super.maxNum,
    required super.care,
    required super.appLocalizations,
  });

  @override
  List<InfoWidget> getInfoChildren() {
    List<InfoWidget> result = [];
    List<Event> events = viewModel.events;
    Map<int, EventType> eventTypes = {};
    for (EventType t in viewModel.eventType) {
      eventTypes.putIfAbsent(t.id, () => t);
    }

    result.addAll(events.map((e) {
      final et = eventTypes[e.type];
      return InfoWidget(
        title: et?.name ?? '',
        value: timeDiffStr(e.date, appLocalizations),
        icon: appIcons[et?.icon] ?? LucideIcons.droplets,
        accentColor: et != null ? hexToColor(et.color) : null,
      );
    }));

    return result;
  }
}

class PlantReminderInfoGridWidget extends InfoGridWidget {
  final PlantViewModel viewModel;

  const PlantReminderInfoGridWidget({
    super.key,
    required this.viewModel,
    required super.maxNum,
    required super.care,
    required super.appLocalizations,
  });

  @override
  List<InfoWidget> getInfoChildren() {
    Map<int, EventType> eventTypes = {};
    for (EventType t in viewModel.eventType) {
      eventTypes.putIfAbsent(t.id, () => t);
    }

    List<ReminderOccurrence> plantReminders = viewModel.remindersOccurrences;

    return plantReminders.map((ro) {
      final et = eventTypes[ro.reminder.type];
      return InfoWidget(
        title: et?.name ?? '',
        value: timeDiffStr(ro.nextOccurrence, appLocalizations),
        icon: appIcons[et?.icon] ?? LucideIcons.clock,
        accentColor: et != null ? hexToColor(et.color) : null,
      );
    }).toList();
  }
}
