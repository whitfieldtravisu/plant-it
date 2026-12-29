import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/data/repository/notifications_lang_repository.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/calendar/view_models/calendar_viewmodel.dart';
import 'package:plant_it/ui/calendar/widgets/calendar_screen.dart';
import 'package:plant_it/ui/home/view_models/home_viewmodel.dart';
import 'package:plant_it/ui/home/widgets/home_screen.dart';
import 'package:plant_it/ui/search/view_models/search_viewmodel.dart';
import 'package:plant_it/ui/search/widgets/search_page.dart';
import 'package:plant_it/ui/settings/view_models/settings_viewmodel.dart';
import 'package:plant_it/ui/settings/widgets/settings_screen.dart';
import 'package:plant_it/utils/stream_code.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppMainView extends StatefulWidget {
  final HomeViewModel homeViewModel;
  final CalendarViewModel calendarViewModel;
  final SearchViewModel searchViewModel;
  final SettingsViewModel settingsViewModel;
  final StreamController<StreamCode> streamController;
  final int selectedView;
  final SharedPreferences pref;
  final NotificationsLangRepository notificationsLangRepository;

  const AppMainView({
    super.key,
    required this.homeViewModel,
    required this.calendarViewModel,
    required this.searchViewModel,
    required this.settingsViewModel,
    int? selectedView,
    required this.streamController,
    required this.pref,
    required this.notificationsLangRepository,
  }) : selectedView = selectedView ?? 0;

  @override
  State<AppMainView> createState() => _AppMainViewState();
}

class _AppMainViewState extends State<AppMainView> {
  int _selectedIndex = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedView;
    _screens = [
      HomeScreen(
        viewModel: widget.homeViewModel,
        streamController: widget.streamController,
      ),
      CalendarScreen(
        viewModel: widget.calendarViewModel,
        streamController: widget.streamController,
      ),
      SearchPage(
        viewModel: widget.searchViewModel,
        streamController: widget.streamController,
      ),
      SettingsScreen(viewModel: widget.settingsViewModel),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _insertTranslationsInDB() async {
    bool translationsAlreadyInserted =
        widget.pref.getBool('translationsInserted') ?? false;
    if (translationsAlreadyInserted) {
      return;
    }
    L appLocalizations = L.of(context);

    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle1);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle2);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle3);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle4);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle5);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle6);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle7);
    widget.notificationsLangRepository
        .put(true, appLocalizations.notificationTitle8);

    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody1);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody2);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody3);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody4);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody5);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody6);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody7);
    widget.notificationsLangRepository
        .put(false, appLocalizations.notificationBody8);

    await widget.pref.setBool('translationsInserted', true);
  }

  @override
  Widget build(BuildContext context) {
    _insertTranslationsInDB();

    return Scaffold(
      floatingActionButton: _selectedIndex == 3
          ? null
          : FloatingActionButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  showDragHandle: true,
                  builder: (sheetContext) {
                    return SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.local_florist),
                              title: Text(L.of(context).addPlant),
                              subtitle: const Text('新建植物品种并添加到我的盆栽'),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                context.push(Routes.species);
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.water_drop_outlined),
                              title: Text(L.of(context).createEvent),
                              subtitle: const Text('为已有盆栽记录浇水、施肥或修剪'),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                context.push(Routes.event);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onItemTapped,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home), label: L.of(context).home),
            NavigationDestination(
                icon: const Icon(Icons.calendar_month),
                label: L.of(context).calendar),
            NavigationDestination(
                icon: const Icon(Icons.search), label: L.of(context).search),
            NavigationDestination(
                icon: const Icon(Icons.more_horiz), label: L.of(context).more),
          ],
        ),
      ),
    );
  }
}
