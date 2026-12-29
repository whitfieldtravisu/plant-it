import 'package:command_it/command_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/ui/settings/view_models/settings_viewmodel.dart';
import 'package:plant_it/utils/theme_mode_controller.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsViewModel viewModel;

  const SettingsScreen({
    super.key,
    required this.viewModel,
  });

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, List<Widget> children) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant, width: 1),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D1B3B2B),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 1,
                  indent: 62,
                  endIndent: 16,
                  color: scheme.outlineVariant,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSettingRow({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 19, color: iconColor),
      ),
      title: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
      ),
      trailing: trailing ??
          Icon(
            LucideIcons.chevron_right,
            size: 18,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
          ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ValueListenableBuilder<CommandResult<void, void>>(
          valueListenable: viewModel.load.results,
          builder: (context, command, _) {
            if (command.isExecuting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (command.hasError) {
              return ErrorIndicator(
                title: L.of(context).errorWithMessage(command.error.toString()),
                label: L.of(context).tryAgain,
                onPressed: viewModel.load.execute,
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle(context, '养护管理'),
                  _buildGroupCard(context, [
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.glass_water,
                      iconColor: const Color(0xFF2563EB),
                      title: L.of(context).eventTypes,
                      subtitle: L.of(context).manageTheEventTypes,
                      onTap: () => context.push(Routes.eventTypes),
                    ),
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.clock,
                      iconColor: const Color(0xFFD97706),
                      title: L.of(context).reminders,
                      subtitle: L.of(context).manageTheReminders,
                      onTap: () => context.push(Routes.reminders),
                    ),
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.bell,
                      iconColor: scheme.primary,
                      title: L.of(context).notifications,
                      subtitle: L
                          .of(context)
                          .configureWhenAndIfNotificationsAreReceived,
                      onTap: () => context.push(Routes.settingsNotifications,
                          extra: viewModel),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _buildSectionTitle(context, '数据与外观'),
                  _buildGroupCard(context, [
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.database,
                      iconColor: const Color(0xFF0D9488),
                      title: L.of(context).databaseAndCache,
                      subtitle: '导出/恢复本地备份与清理缓存',
                      onTap: () => context.push(Routes.settingsDatabaseAndCache,
                          extra: viewModel),
                    ),
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.text_search,
                      iconColor: const Color(0xFF7C3AED),
                      title: L.of(context).dataSources,
                      subtitle: L.of(context).manageTheDataSources,
                      onTap: () => context.push(Routes.settingsDataSources,
                          extra: viewModel),
                    ),
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: context.read<ThemeModeController>(),
                      builder: (context, mode, _) {
                        final controller = context.read<ThemeModeController>();
                        return _buildSettingRow(
                          context: context,
                          icon: LucideIcons.palette,
                          iconColor: const Color(0xFFDB2777),
                          title: '外观主题',
                          subtitle: '自由切换浅色、深色或跟随系统',
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              controller.currentLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (dialogContext) {
                                return AlertDialog(
                                  title: const Text('选择外观主题'),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      RadioListTile<ThemeMode>(
                                        title: const Text('跟随系统'),
                                        value: ThemeMode.system,
                                        groupValue: mode,
                                        onChanged: (v) {
                                          if (v != null) {
                                            controller.setThemeMode(v);
                                            Navigator.of(dialogContext).pop();
                                          }
                                        },
                                      ),
                                      RadioListTile<ThemeMode>(
                                        title: const Text('浅色模式'),
                                        value: ThemeMode.light,
                                        groupValue: mode,
                                        onChanged: (v) {
                                          if (v != null) {
                                            controller.setThemeMode(v);
                                            Navigator.of(dialogContext).pop();
                                          }
                                        },
                                      ),
                                      RadioListTile<ThemeMode>(
                                        title: const Text('深色模式'),
                                        value: ThemeMode.dark,
                                        groupValue: mode,
                                        onChanged: (v) {
                                          if (v != null) {
                                            controller.setThemeMode(v);
                                            Navigator.of(dialogContext).pop();
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                    _buildSettingRow(
                      context: context,
                      icon: LucideIcons.info,
                      iconColor: const Color(0xFF64748B),
                      title: L.of(context).aboutPlantIt,
                      subtitle: L.of(context).detailsAboutTheApp,
                      onTap: () => context.push(Routes.settingsInfo),
                    ),
                  ]),
                ],
              ),
            );
          }),
    );
  }
}
