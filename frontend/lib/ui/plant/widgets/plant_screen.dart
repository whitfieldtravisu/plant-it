import 'dart:async';

import 'package:command_it/command_it.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:plant_it/database/database.dart' as db;
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/routing/routes.dart';
import 'package:plant_it/ui/core/ui/error_indicator.dart';
import 'package:plant_it/ui/plant/view_models/plant_view_model.dart';
import 'package:plant_it/ui/plant/widgets/grid_widget.dart';
import 'package:plant_it/ui/plant/widgets/plant_avatar.dart';
import 'package:plant_it/ui/plant/widgets/plant_gallery/plant_gallery.dart';
import 'package:plant_it/utils/stream_code.dart';

class PlantScreen extends StatefulWidget {
  final PlantViewModel viewModel;
  final StreamController<StreamCode> streamController;

  const PlantScreen({
    super.key,
    required this.viewModel,
    required this.streamController,
  });

  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isWatering = false;

  Future<void> _uploadNewPhoto() async {
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    await widget.viewModel.uploadNewPhoto.executeWithFuture(pickedFile);
    if (mounted) setState(() {});
  }

  Future<void> _quickWaterCheckIn() async {
    if (_isWatering) return;
    setState(() => _isWatering = true);
    HapticFeedback.lightImpact();

    try {
      int eventTypeId = 1;
      for (final et in widget.viewModel.eventType) {
        if (et.name == '浇水' || et.name.toLowerCase() == 'watering') {
          eventTypeId = et.id;
          break;
        }
      }
      final res = await widget.viewModel.eventRepository.insert(
        db.EventsCompanion(
          type: drift.Value(eventTypeId),
          plant: drift.Value(widget.viewModel.id),
          date: drift.Value(DateTime.now()),
        ),
      );
      if (res.isError()) {
        throw res.exceptionOrNull()!;
      }
      widget.streamController.add(StreamCode.insertEvent);
      await widget.viewModel.load.executeWithFuture(widget.viewModel.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已完成「${widget.viewModel.plant.name}」浇水打卡 ✓'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('打卡失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _isWatering = false);
    }
  }

  void deleteWithConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L.of(context).confirmDelete),
        content: Text(L.of(context).areYouSureYouWantToDeleteThisPlant),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text(L.of(context).cancel),
          ),
          TextButton(
            onPressed: () async {
              await widget.viewModel.deletePlant.executeWithFuture();
              if (!mounted) return;
              if (widget.viewModel.deletePlant.results.value.hasError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(widget
                        .viewModel.deletePlant.results.value.error
                        .toString()),
                  ),
                );
                return;
              }
              widget.streamController.add(StreamCode.deletePlant);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(L.of(context).plantDeleted),
                ),
              );
              context.pop();
              context.pop();
            },
            child: Text(L.of(context).delete),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
      ),
    );
  }

  Widget _buildElevatedCard(BuildContext context, Widget child,
      {EdgeInsets padding = const EdgeInsets.all(16)}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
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
      child: child,
    );
  }

  Widget _buildOverlayIconBtn(
      BuildContext context, IconData icon, VoidCallback onPressed) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 19, color: scheme.onSurface),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final L appLocalizations = L.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isWatering ? null : _quickWaterCheckIn,
        icon: _isWatering
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(LucideIcons.droplets, size: 19),
        label: const Text(
          '立即浇水打卡',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ValueListenableBuilder<CommandResult<void, void>>(
        valueListenable: widget.viewModel.load.results,
        builder: (context, command, child) {
          if (command.isExecuting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (command.hasError) {
            return ErrorIndicator(
              title:
                  appLocalizations.errorWithMessage(command.error.toString()),
              label: appLocalizations.tryAgain,
              onPressed: () =>
                  widget.viewModel.load.execute(widget.viewModel.id),
            );
          }

          final plant = widget.viewModel.plant;
          final bool hasNote =
              plant.note != null && plant.note!.trim().isNotEmpty;
          final bool hasAdditional = plant.seller != null ||
              plant.price != null ||
              plant.location != null;

          return Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: MediaQuery.of(context).size.height * 0.42,
                    elevation: 0,
                    automaticallyImplyLeading: false,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          PlantAvatar(viewModel: widget.viewModel),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 60,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    scheme.surface.withValues(alpha: 0.92),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 顶部主信息卡
                          _buildElevatedCard(
                            context,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        plant.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    if (plant.location != null &&
                                        plant.location!.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: scheme.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          plant.location!,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color:
                                                    scheme.onPrimaryContainer,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () => context.push(
                                    Routes.speciesWithIdOrExternal,
                                    extra: widget.viewModel.species.id,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          widget.viewModel.species
                                              .scientificName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                fontStyle: FontStyle.italic,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Icon(
                                        LucideIcons.external_link,
                                        size: 13,
                                        color: scheme.primary,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _getPlantInfo(),
                                if (hasNote) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer
                                          .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          LucideIcons.leaf,
                                          size: 16,
                                          color: scheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            plant.note!.trim(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: scheme.onSurface,
                                                  height: 1.45,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 养护环境 4 格可视化
                          _buildSectionHeader(context, appLocalizations.care),
                          SpeciesCareInfoGridWidget(
                            care: widget.viewModel.care.toCompanion(true),
                            maxNum: 4,
                            appLocalizations: appLocalizations,
                          ),
                          const SizedBox(height: 20),

                          // 提醒计划
                          _buildSectionHeader(
                              context, appLocalizations.reminders),
                          if (widget.viewModel.remindersOccurrences.isEmpty)
                            _buildElevatedCard(
                              context,
                              Text(
                                '暂无提醒计划',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            )
                          else
                            PlantReminderInfoGridWidget(
                              viewModel: widget.viewModel,
                              maxNum: 4,
                              care: widget.viewModel.care.toCompanion(true),
                              appLocalizations: appLocalizations,
                            ),
                          const SizedBox(height: 20),

                          // 养护历史
                          _buildSectionHeader(context, appLocalizations.events),
                          if (widget.viewModel.events.isEmpty)
                            _buildElevatedCard(
                              context,
                              Text(
                                '暂无打卡记录，点击右下角「立即浇水打卡」开始记录吧',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            )
                          else
                            PlantEventInfoGridWidget(
                              viewModel: widget.viewModel,
                              maxNum: 4,
                              care: widget.viewModel.care.toCompanion(true),
                              appLocalizations: appLocalizations,
                            ),
                          const SizedBox(height: 20),

                          // 附加信息
                          if (hasAdditional) ...[
                            _buildSectionHeader(
                                context, appLocalizations.additionalInfo),
                            _buildElevatedCard(
                              context,
                              Column(
                                children: [
                                  if (plant.location != null)
                                    _buildKvRow(context,
                                        appLocalizations.location, plant.location!),
                                  if (plant.seller != null) ...[
                                    const Divider(height: 16),
                                    _buildKvRow(context,
                                        appLocalizations.seller, plant.seller!),
                                  ],
                                  if (plant.price != null) ...[
                                    const Divider(height: 16),
                                    _buildKvRow(
                                        context,
                                        appLocalizations.price,
                                        plant.price!.toString()),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // 相册
                          _buildSectionHeader(
                              context, appLocalizations.gallery),
                          PlantGallery(
                            viewModel: widget.viewModel,
                            allowUpload: true,
                            onUpload: _uploadNewPhoto,
                            reload: () => setState(() {}),
                            streamController: widget.streamController,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                left: 16,
                child: _buildOverlayIconBtn(
                  context,
                  Icons.arrow_back,
                  () => Navigator.of(context).pop(),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                right: 16,
                child: _buildOverlayIconBtn(
                  context,
                  LucideIcons.ellipsis_vertical,
                  () {
                    showMenu(
                      context: context,
                      position: const RelativeRect.fromLTRB(1000, 88, 16, 0),
                      items: [
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            dense: true,
                            leading: Icon(LucideIcons.pencil,
                                color: scheme.onSurface),
                            title: Text(appLocalizations.edit),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'duplicate',
                          child: ListTile(
                            dense: true,
                            leading: Icon(LucideIcons.copy,
                                color: scheme.onSurface),
                            title: Text(appLocalizations.duplicate),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: ListTile(
                            dense: true,
                            leading: Icon(LucideIcons.trash,
                                color: scheme.error),
                            title: Text(
                              appLocalizations.remove,
                              style: TextStyle(color: scheme.error),
                            ),
                          ),
                        ),
                      ],
                    ).then((value) async {
                      if (value == 'edit') {
                        if (!context.mounted) return;
                        context.push(
                            Routes.editPlantWithId(widget.viewModel.id));
                      } else if (value == 'duplicate') {
                        Command<void, void> cmd =
                            widget.viewModel.duplicatePlant;
                        await cmd.executeWithFuture();
                        if (!context.mounted) return;
                        if (cmd.results.value.hasError) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text(cmd.results.value.error.toString()),
                            ),
                          );
                        } else {
                          widget.streamController.add(StreamCode.insertPlant);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(appLocalizations.plantDuplicated),
                            ),
                          );
                        }
                      } else if (value == 'remove') {
                        deleteWithConfirm();
                      }
                    });
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildKvRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  RichText _getPlantInfo() {
    String plantInfo = L.of(context).plantClassificationInfo(
          widget.viewModel.plant.name,
          widget.viewModel.species.species,
          widget.viewModel.species.genus ?? "",
          widget.viewModel.species.family ?? "",
        );

    List<TextSpan> textSpans = [];
    RegExp regExp = RegExp(
        r'(\|.*?\|)|(\{name\}|\{species\}|\{genus\}|\{family\})|([^|{}]+)');
    Iterable<Match> matches = regExp.allMatches(plantInfo);
    int lastMatchEnd = 0;

    for (Match match in matches) {
      if (lastMatchEnd < match.start) {
        textSpans.add(
            TextSpan(text: plantInfo.substring(lastMatchEnd, match.start)));
      }

      if (match.group(1) != null) {
        String matchedText = match.group(1)!.replaceAll('|', '');
        textSpans.add(TextSpan(
          text: matchedText,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ));
      } else if (match.group(2) != null) {
        String matchedPlaceholder = match.group(2)!;
        switch (matchedPlaceholder) {
          case '{name}':
            textSpans.add(TextSpan(text: widget.viewModel.plant.name));
            break;
          case '{species}':
            textSpans.add(TextSpan(text: widget.viewModel.species.species));
            break;
          case '{genus}':
            textSpans.add(TextSpan(
              text: widget.viewModel.species.genus,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ));
            break;
          case '{family}':
            textSpans.add(TextSpan(
              text: widget.viewModel.species.family,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ));
            break;
        }
      } else if (match.group(3) != null) {
        textSpans.add(TextSpan(text: match.group(3)));
      }

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < plantInfo.length) {
      textSpans.add(TextSpan(text: plantInfo.substring(lastMatchEnd)));
    }

    return RichText(
      text: TextSpan(
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        children: textSpans,
      ),
    );
  }
}
