import 'package:flutter/material.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';

String colorToHex(Color color) {
  // ignore: deprecated_member_use
  return "#${color.red.toRadixString(16).padLeft(2, '0')}${color.green.toRadixString(16).padLeft(2, '0')}${color.blue.toRadixString(16).padLeft(2, '0')}";
}

Color hexToColor(String hexString) {
  hexString = hexString.replaceAll('#', '');
  if (hexString.length == 6) {
    hexString = 'FF$hexString';
  }
  return Color(int.parse('0x$hexString'));
}

/// 按自然日计算 target 距离今天的天数差：0=今天，>0=未来N天，<0=过去N天
int calendarDayDiff(DateTime target) {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime targetDay = DateTime(target.year, target.month, target.day);
  return targetDay.difference(today).inDays;
}

String timeDiffStr(DateTime dateTime, L appLocalizations) {
  final int dayDiff = calendarDayDiff(dateTime);
  if (dayDiff == 0) return appLocalizations.today;
  if (dayDiff == 1) return appLocalizations.tomorrow;
  if (dayDiff == -1) return appLocalizations.yesterday;

  final bool isFuture = dayDiff > 0;
  final int absDays = dayDiff.abs();

  if (absDays >= 365) {
    return _buildTimeString(absDays ~/ 365, 'years', isFuture, appLocalizations);
  } else if (absDays >= 30) {
    return _buildTimeString(absDays ~/ 30, 'months', isFuture, appLocalizations);
  } else {
    return _buildTimeString(absDays, 'days', isFuture, appLocalizations);
  }
}

String _buildTimeString(
    int value, String unit, bool isFuture, L appLocalizations) {
  if (isFuture) {
    return appLocalizations.inTime(value, unit);
  } else {
    return appLocalizations.agoTime(value, unit);
  }
}
