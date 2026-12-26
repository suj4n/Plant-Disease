import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/navigation/app_navigator.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/bloom.dart';
import '../core/widgets/state_views.dart';
import '../features/plant_tracker/guest_limit.dart';
import '../features/plant_tracker/models/plant_batch.dart';
import '../features/plant_tracker/providers/plant_batch_provider.dart';
import '../features/plant_tracker/widgets/create_batch_sheet.dart';
import 'plant_batch_detail_screen.dart';

/// Every planting as a tile, due ones first with a Scan button. A scan
/// reminder comes every 14 days, stored and scheduled on the phone.
class PlantTrackerScreen extends StatefulWidget {
  const PlantTrackerScreen({super.key});

  @override
  State<PlantTrackerScreen> createState() => _PlantTrackerScreenState();
}

class _PlantTrackerScreenState extends State<PlantTrackerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PlantBatchProvider>().loadBatches();
    });
  }

  Future<void> _add() async {
    if (!await canCreateBatch(context) || !mounted) return;
    final result = await CreateBatchSheet.show(context);
    if (result == null || !mounted) return;
    final batch = await context.read<PlantBatchProvider>().createBatch(
          name: result['name'] as String,
          plantType: result['plantType'] as String,
          plantedDate: result['plantedDate'] as DateTime,
        );
    if (batch == null || !mounted) return;
    showToast(context, 'Plant saved. We will remind you to scan every 2 weeks.');
    _open(batch.id);
  }

  void _open(String id) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PlantBatchDetailScreen(batchId: id)),
    ).then((_) {
      if (mounted) context.read<PlantBatchProvider>().loadBatches();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final provider = context.watch<PlantBatchProvider>();
    final n = provider.batches.length;
    final due = provider.batches.where((b) => b.daysUntilNextReminder <= 0).toList();
    final rest = provider.batches.where((b) => b.daysUntilNextReminder > 0).toList();
    final tints = [c.lav, c.mint, c.butter, c.peach];

    return AppShell(
      onRefresh: provider.loadBatches,
      body: AppScrollBody(
        children: [
          PageTitle(
            title: 'My plants',
            subtitle: n == 0
                ? 'Track a planting to get reminders'
                : '$n ${n == 1 ? 'plant' : 'plants'} · scans every 14 days',
            trailing: CircleButton(
              tooltip: 'Add a plant',
              icon: Icons.add_rounded,
              filled: true,
              onTap: _add,
            ),
          ),
          const PlantsHistorySwitch(plants: true),
          if (provider.loading)
            const LoadingState(rows: 3)
          else if (provider.isEmpty)
            EmptyState(
              icon: Icons.eco_outlined,
              title: 'Add your first plant',
              message: 'Give it a name, pick the crop and planting date. '
                  "We'll remind you to scan it every two weeks.",
              actionLabel: 'Add a plant',
              onAction: _add,
            )
          else ...[
            for (final b in due) _DueTile(batch: b, onOpen: () => _open(b.id)),
            _TileGrid(
              children: [
                for (var i = 0; i < rest.length; i++)
                  _PlantTile(batch: rest[i], color: tints[i % 4], onTap: () => _open(rest[i].id)),
                Tile(
                  onTap: _add,
                  semanticLabel: 'Add a plant',
                  border: BorderSide(color: c.field, width: 2),
                  child: SizedBox(
                    height: 100,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, size: 28, color: c.ink),
                        Text('Add a plant', style: AppTextStyles.title),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Plants | History switch shared by both pages.
class PlantsHistorySwitch extends StatelessWidget {
  const PlantsHistorySwitch({super.key, required this.plants});

  final bool plants;

  @override
  Widget build(BuildContext context) => Seg<bool>(
        options: const {true: 'Plants', false: 'History'},
        selected: plants,
        onChanged: (p) => AppNavigator.goToTab(
            context, p ? AppNavigator.plantsTab : AppNavigator.historyTab),
      );
}

/// Two columns, rows sized to their tallest tile.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.gap),
          TwoUp(
            left: children[i],
            right: i + 1 < children.length ? children[i + 1] : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _DueTile extends StatelessWidget {
  const _DueTile({required this.batch, required this.onOpen});

  final PlantBatch batch;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      color: c.peach,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${batch.name}, due today, ${batch.plantType}, day ${batch.daysSincePlanted}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(16),
                child: Row(
                  children: [
                    CropAvatar(plantType: batch.plantType, size: 60, ring: c.tile),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(batch.daysUntilNextReminder < 0 ? 'Overdue' : 'Due today',
                              style: AppTextStyles.k.copyWith(color: c.muted)),
                          Text(batch.name,
                              style: AppTextStyles.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                          Text('${batch.plantType} · day ${batch.daysSincePlanted}',
                              style: AppTextStyles.k.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => AppNavigator.goToScan(context, batchId: batch.id),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(64, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: AppTextStyles.label,
            ),
            child: const Text('Scan'),
          ),
        ],
      ),
    );
  }
}

class _PlantTile extends StatelessWidget {
  const _PlantTile({required this.batch, required this.color, required this.onTap});

  final PlantBatch batch;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      color: color,
      onTap: onTap,
      semanticLabel: '${batch.name}, ${batch.plantType}, ${batch.nextReminderSummary}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CropAvatar(plantType: batch.plantType, ring: c.tile),
          const SizedBox(height: 6),
          Text(batch.name, style: AppTextStyles.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text(batch.nextReminderSummary, style: AppTextStyles.k.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}
