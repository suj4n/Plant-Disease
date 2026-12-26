import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_stats.dart';
import '../core/navigation/app_navigator.dart';
import '../core/services/scan_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatting.dart';
import '../core/widgets/bloom.dart';
import '../features/plant_tracker/models/plant_batch.dart';
import '../features/plant_tracker/providers/plant_batch_provider.dart';
import '../features/plant_tracker/widgets/batch_timeline.dart';
import '../features/plant_tracker/widgets/create_batch_sheet.dart';

class PlantBatchDetailScreen extends StatefulWidget {
  const PlantBatchDetailScreen({super.key, required this.batchId});

  final String batchId;

  @override
  State<PlantBatchDetailScreen> createState() => _PlantBatchDetailScreenState();
}

class _PlantBatchDetailScreenState extends State<PlantBatchDetailScreen> {
  PlantBatch? _batch;
  List<BatchTimelineEvent> _timeline = const [];
  Map<String, dynamic>? _latestScan;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final provider = context.read<PlantBatchProvider>();
    final batch = await provider.getBatch(widget.batchId);
    final timeline = await provider.getTimeline(widget.batchId);
    final latest = await ScanStorage.latestFor(widget.batchId);
    if (!mounted) return;
    setState(() {
      _batch = batch;
      _timeline = timeline;
      _latestScan = latest;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    final batch = _batch;
    if (batch == null) return;
    final result = await CreateBatchSheet.show(
      context,
      initialName: batch.name,
      initialPlantType: batch.plantType,
      initialPlantedDate: batch.plantedDate,
      title: 'Edit plant',
      submitLabel: 'Save changes',
    );
    if (result == null || !mounted) return;
    final ok = await context.read<PlantBatchProvider>().updateBatch(
          id: batch.id,
          name: result['name'] as String,
          plantType: result['plantType'] as String,
          plantedDate: result['plantedDate'] as DateTime,
        );
    if (!mounted || !ok) return;
    showToast(context, 'Plant updated');
    await _load();
  }

  Future<void> _delete() async {
    final batch = _batch;
    if (batch == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Delete this plant?',
      message: '"${batch.name}" and its reminders will be removed. Its scans stay in your history.',
      confirm: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    if (await context.read<PlantBatchProvider>().deleteBatch(batch.id) && mounted) {
      showToast(context, 'Plant deleted');
      Navigator.pop(context);
    }
  }

  Future<void> _scan() async {
    final batch = _batch;
    if (batch == null) return;
    await AppNavigator.goToScan(context, batchId: batch.id);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final batch = _batch;
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
                children: [
                  TopBar(
                    title: 'Plant',
                    trailing: batch == null
                        ? null
                        : CircleButton(tooltip: 'Edit plant', icon: Icons.edit_outlined, onTap: _edit),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  if (batch == null)
                    Tile(child: Text('That plant is no longer available.', style: AppTextStyles.body))
                  else
                    ..._content(batch),
                ],
              ),
      ),
    );
  }

  List<Widget> _content(PlantBatch batch) {
    final c = context.c;
    final due = batch.daysUntilNextReminder <= 0;
    final scan = _latestScan;
    const gap = SizedBox(height: AppSpacing.gap);
    return [
      Tile(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            SizedBox(
              height: 194,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 160,
                    child: scan != null
                        ? LeafPhoto(
                            path: scan['imagePath'] as String?,
                            plantType: batch.plantType,
                            width: double.infinity,
                            height: 160,
                            semanticLabel: 'Your latest scan of this plant',
                          )
                        : Image.asset(
                            AppStats.cropByName(batch.plantType).image,
                            fit: BoxFit.cover,
                            semanticLabel: '${batch.plantType} photo',
                          ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: c.tile.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        scan != null
                            ? 'Your latest scan · ${formatRelativeTimestamp(scan['timestamp'])}'
                            : 'Scan this plant to use your own photo',
                        style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800, fontSize: 11.5),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(child: CropAvatar(plantType: batch.plantType, size: 68, ring: c.tile)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(batch.name, textAlign: TextAlign.center, style: AppTextStyles.name),
                  ),
                  const SizedBox(height: 6),
                  Pill(batch.nextReminderSummary,
                      bg: due ? c.peach : c.mint, fg: due ? c.badText : c.okText),
                  const SizedBox(height: 6),
                  Text('${batch.plantType} · day ${batch.daysSincePlanted}',
                      style: AppTextStyles.k.copyWith(color: c.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
      gap,
      TwoUp(
        left: Tile(
          color: c.mint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Planted', style: AppTextStyles.k.copyWith(color: c.muted)),
              Text(formatDate(batch.plantedDate), style: AppTextStyles.title),
            ],
          ),
        ),
        right: Tile(
          color: c.peach,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Next scan', style: AppTextStyles.k.copyWith(color: c.muted)),
              Text(due ? 'Today' : formatDate(batch.nextReminderDate), style: AppTextStyles.title),
            ],
          ),
        ),
      ),
      gap,
      Tile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Timeline', style: AppTextStyles.title),
            const SizedBox(height: 4),
            BatchTimeline(events: _timeline),
          ],
        ),
      ),
      const SizedBox(height: 14),
      ElevatedButton.icon(
        onPressed: _scan,
        icon: const Icon(Icons.photo_camera_outlined),
        label: const Text('Scan this plant'),
      ),
      gap,
      OutlinedButton.icon(
        onPressed: _delete,
        style: redOutline(context),
        icon: const Icon(Icons.delete_outline_rounded),
        label: const Text('Delete plant'),
      ),
    ];
  }
}
