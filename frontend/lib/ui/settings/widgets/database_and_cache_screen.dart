import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:plant_it/data/service/local_backup_service.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/settings/view_models/settings_viewmodel.dart';
import 'package:plant_it/utils/stream_code.dart';
import 'package:provider/provider.dart';

class DatabaseAndCacheScreen extends StatelessWidget {
  final SettingsViewModel viewModel;

  const DatabaseAndCacheScreen({
    super.key,
    required this.viewModel,
  });

  Future<void> _exportBackup(BuildContext context) async {
    final service = LocalBackupService(db: context.read<AppDatabase>());
    try {
      final String savedPath = await service.exportBackup();
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('备份导出成功'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('已保存为可读 JSON 文件，可直接从手机「文件管理」拷到电脑留底：'),
              const SizedBox(height: 10),
              SelectableText(
                savedPath,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: savedPath));
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已复制备份文件路径')),
                );
              },
              child: const Text('复制路径'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出失败：$e')),
      );
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final service = LocalBackupService(db: context.read<AppDatabase>());
    final List<File> backups = await service.listBackups();
    if (!context.mounted) return;

    if (backups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂未找到本地备份文件，请先点击「导出本地备份」')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('选择要恢复的备份'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: backups.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, index) {
              final File file = backups[index];
              final String fileName = file.path.split(Platform.pathSeparator).last;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.file_json),
                title: Text(fileName, style: const TextStyle(fontSize: 13)),
                onTap: () async {
                  Navigator.of(dialogContext).pop();
                  try {
                    final int count = await service.restoreBackup(file);
                    if (!context.mounted) return;
                    context
                        .read<StreamController<StreamCode>>()
                        .add(StreamCode.insertPlant);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已恢复 $count 盆植物及全部提醒记录 ✓')),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('恢复失败：$e')),
                    );
                  }
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(L.of(context).cancel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    L appLocalizations = L.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(appLocalizations.databaseAndCache)),
      body: SafeArea(
        child: Column(
          children: [
            ListTile(
              title: const Text('导出本地备份'),
              subtitle: const Text('导出为 JSON 文件到手机下载目录，方便拷到电脑'),
              leading: const Icon(LucideIcons.download),
              onTap: () => _exportBackup(context),
            ),
            ListTile(
              title: const Text('从本地备份恢复'),
              subtitle: const Text('选择已导出的备份文件恢复植物与提醒'),
              leading: const Icon(LucideIcons.upload),
              onTap: () => _restoreBackup(context),
            ),
            const Divider(height: 1),
            ListTile(
              title: Text(appLocalizations.clearCache),
              leading: Icon(LucideIcons.eraser),
              onTap: () async {
                await viewModel.clearCache.executeWithFuture();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(appLocalizations.cacheCleaned)),
                );
              },
            ),
            ListTile(
              title: Text(appLocalizations.reloadNotificationMessages),
              leading: Icon(LucideIcons.message_square_dot),
              onTap: () async {
                await viewModel.clearNotificationMessages();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text(appLocalizations.notificationMessagesReloaded)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
