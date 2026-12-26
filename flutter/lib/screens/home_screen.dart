import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/navigation/app_navigator.dart';
import '../core/navigation/main_shell.dart';
import '../core/providers/auth_provider.dart';
import '../core/services/scan_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatting.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/bloom.dart';
import '../data/models/detection_result.dart';
import '../features/plant_tracker/guest_limit.dart';
import '../features/plant_tracker/models/plant_batch.dart';
import '../features/plant_tracker/providers/plant_batch_provider.dart';
import '../features/plant_tracker/widgets/create_batch_sheet.dart';
import 'plant_batch_detail_screen.dart';

/// Today at a glance: scan, what is due, recent health, plants, last scan,
/// tips. Every tile has an empty state, so it is complete with no data.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _scans = const [];
  final _shell = MainShell.current;

  @override
  void initState() {
    super.initState();
    _loadScans();
    _shell?.scansChanged.addListener(_loadScans);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PlantBatchProvider>().loadBatches();
    });
  }

  @override
  void dispose() {
    _shell?.scansChanged.removeListener(_loadScans);
    super.dispose();
  }

  Future<void> _loadScans() async {
    final scans = await ScanStorage.getAll();
    if (mounted) setState(() => _scans = scans);
  }

  Future<void> _refresh() => Future.wait([
        _loadScans(),
        context.read<PlantBatchProvider>().loadBatches(),
      ]);

  void _openBatch(String id) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PlantBatchDetailScreen(batchId: id)),
    ).then((_) {
      if (mounted) {
        context.read<PlantBatchProvider>().loadBatches();
        _loadScans();
      }
    });
  }

  Future<void> _addBatch() async {
    if (!await canCreateBatch(context) || !mounted) return;
    final result = await CreateBatchSheet.show(context);
    if (result == null || !mounted) return;
    final batch = await context.read<PlantBatchProvider>().createBatch(
          name: result['name'] as String,
          plantType: result['plantType'] as String,
          plantedDate: result['plantedDate'] as DateTime,
        );
    if (batch != null && mounted) _openBatch(batch.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final name = context.watch<AuthProvider>().displayName;
    final first = firstNameOrNull(name);
    final batches = List<PlantBatch>.of(context.watch<PlantBatchProvider>().batches)
      ..sort((a, b) => a.nextReminderDate.compareTo(b.nextReminderDate));
    final due = batches.where((b) => b.daysUntilNextReminder <= 0).toList();
    final greeting = greetingFor(DateTime.now()) + (first == null ? '' : ', $first');

    return AppShell(
      onRefresh: _refresh,
      body: AppScrollBody(
        children: [
          PageTitle(
            title: greeting,
            subtitle: due.isEmpty
                ? 'Your plants are up to date.'
                : '${due.length} ${due.length == 1 ? 'plant is' : 'plants are'} due for a scan.',
            trailing: CircleButton(
              tooltip: 'Profile',
              filled: true,
              onTap: () => AppNavigator.goToTab(context, AppNavigator.profileTab),
              child: first == null ? const Icon(Icons.person_outline_rounded) : Text(first[0].toUpperCase()),
            ),
          ),
          _ScanTile(onTap: () => AppNavigator.goToScan(context)),
          TwoUp(
            left: due.isEmpty
                ? Tile(
                    color: c.peach,
                    onTap: () => AppNavigator.goToTab(context, AppNavigator.plantsTab),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const SizedBox(height: 40),
                        Text('Nothing due', style: AppTextStyles.title),
                        Text('Next checks are on the Plants page',
                            style: AppTextStyles.k.copyWith(color: c.muted)),
                      ],
                    ),
                  )
                : Tile(
                    color: c.peach,
                    onTap: () => _openBatch(due.first.id),
                    semanticLabel: '${due.length} due today. ${due.first.name}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CropAvatar(plantType: due.first.plantType, ring: c.tile),
                        const SizedBox(height: 4),
                        Text('${due.length} due today', style: AppTextStyles.title),
                        Text(due.first.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.k.copyWith(color: c.muted)),
                      ],
                    ),
                  ),
            right: _HealthTile(scans: _scans),
          ),
          _PlantsTile(batches: batches, onOpen: _openBatch, onAdd: _addBatch),
          _LastScanTile(scan: _scans.isEmpty ? null : _scans.first),
          const _TipsTile(),
        ],
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      color: c.green,
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      semanticLabel: 'Scan a leaf. Works offline, right on your phone.',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Scan a leaf', style: AppTextStyles.big.copyWith(color: c.onGreen)),
                const SizedBox(height: 4),
                Text('Works offline, right on your phone',
                    style: AppTextStyles.k.copyWith(color: const Color(0xFFE3F3E8))),
              ],
            ),
          ),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).brightness == Brightness.dark ? c.ink : Colors.white,
              boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.25), spreadRadius: 8)],
            ),
            child: Icon(Icons.photo_camera_outlined, size: 30, color: c.green),
          ),
        ],
      ),
    );
  }
}

class _HealthTile extends StatelessWidget {
  const _HealthTile({required this.scans});

  final List<Map<String, dynamic>> scans;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final since = DateTime.now().subtract(const Duration(days: 30));
    final recent = scans.where((s) {
      final t = DateTime.tryParse(s['timestamp']?.toString() ?? '');
      return s['isIdentifiable'] != false && t != null && t.isAfter(since);
    }).toList();
    final pct = recent.isEmpty
        ? 0
        : (100 * recent.where((s) => s['isHealthy'] == true).length / recent.length).round();
    return Tile(
      color: c.mint,
      semanticLabel: recent.isEmpty
          ? 'No scans in the last 30 days'
          : '$pct percent of scans healthy in the last 30 days',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 44,
            child: CircularProgressIndicator(
              value: pct / 100,
              strokeWidth: 5,
              strokeCap: StrokeCap.round,
              backgroundColor: Theme.of(context).brightness == Brightness.dark ? c.track : Colors.white,
              color: c.green,
            ),
          ),
          const SizedBox(height: 8),
          Text(recent.isEmpty ? 'No scans yet' : '$pct% healthy', style: AppTextStyles.title),
          Text('last 30 days', style: AppTextStyles.k.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}

class _PlantsTile extends StatelessWidget {
  const _PlantsTile({required this.batches, required this.onOpen, required this.onAdd});

  final List<PlantBatch> batches;
  final void Function(String id) onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget item({required Widget avatar, required String label, required VoidCallback onTap, String? semantics}) =>
        Semantics(
          button: true,
          label: semantics ?? label,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
              width: 70,
              child: Column(
                children: [
                  avatar,
                  const SizedBox(height: 4),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        );
    return Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Your plants', style: AppTextStyles.title)),
              if (batches.isNotEmpty)
                TextButton(
                  onPressed: () => AppNavigator.goToTab(context, AppNavigator.plantsTab),
                  child: const Text('See all'),
                ),
            ],
          ),
          if (batches.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Add a planting and we will remind you to scan it every two weeks.',
                  style: AppTextStyles.k.copyWith(color: c.muted)),
            ),
          Row(
            mainAxisAlignment: batches.isEmpty ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
            children: [
              for (final b in batches.take(3))
                item(
                  avatar: CropAvatar(
                    plantType: b.plantType,
                    size: 58,
                    ring: b.daysUntilNextReminder <= 0 ? const Color(0xFFE8893A) : null,
                  ),
                  label: b.plantType,
                  semantics: '${b.name}, ${b.nextReminderSummary}',
                  onTap: () => onOpen(b.id),
                ),
              item(
                avatar: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.track,
                    border: Border.all(color: c.line, width: 2),
                  ),
                  child: Icon(Icons.add_rounded, color: c.muted),
                ),
                label: 'Add',
                semantics: 'Add a plant',
                onTap: onAdd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LastScanTile extends StatelessWidget {
  const _LastScanTile({required this.scan});

  final Map<String, dynamic>? scan;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = scan;
    if (s == null) {
      return Tile(
        color: c.lav,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No scans yet', style: AppTextStyles.title),
            Text('Your first diagnosis will show up here.', style: AppTextStyles.k.copyWith(color: c.muted)),
          ],
        ),
      );
    }
    final healthy = s['isHealthy'] == true;
    final disease = s['disease']?.toString() ?? 'Unknown';
    final plant = s['plant']?.toString() ?? '';
    final pct = confidencePercentOf(s['confidence']);
    final when = formatRelativeTimestamp(s['timestamp']);
    return Tile(
      color: c.lav,
      onTap: () => Navigator.pushNamed(context, '/result',
          arguments: DetectionResult.fromStorageJson(s)),
      semanticLabel: 'Last scan, $when. $disease. ${healthy ? 'Looks healthy' : 'Needs care'}. $pct percent.',
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.tile, width: 3)),
            child: LeafPhoto(path: s['imagePath'] as String?, plantType: plant, size: 48),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Last scan · $when', style: AppTextStyles.k.copyWith(color: c.muted)),
                Text(disease, style: AppTextStyles.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text('${plant.isEmpty ? '' : '$plant · '}${healthy ? 'looks healthy' : 'needs care'}',
                    style: AppTextStyles.k.copyWith(color: c.muted)),
              ],
            ),
          ),
          Text('$pct%', style: AppTextStyles.figure),
        ],
      ),
    );
  }
}

class _TipsTile extends StatelessWidget {
  const _TipsTile();

  static const _tips = [
    (Icons.wb_sunny_outlined, 'Scan in daylight',
        'Bright, even light gives the clearest result. Avoid deep shade and flash glare.'),
    (Icons.track_changes_rounded, 'Look for ringed spots',
        'Brown spots with rings, like a target, on lower leaves often mean early blight. Scan them early.'),
    (Icons.event_repeat_rounded, 'Check new leaves weekly',
        'Young leaves show problems first. A quick look every week catches disease before it spreads.'),
    (Icons.air_rounded, 'Give plants room',
        'Space between plants lets air move and leaves dry, which keeps fungus away.'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tints = [c.butter, c.peach, c.mint, c.lav];
    return Tile(
      padding: const EdgeInsets.fromLTRB(14, 14, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tips for better scans', style: AppTextStyles.title),
          const SizedBox(height: 10),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 14),
              itemCount: _tips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final (icon, title, body) = _tips[i];
                return SizedBox(
                  width: 132,
                  child: Tile(
                    color: tints[i],
                    padding: const EdgeInsets.all(12),
                    semanticLabel: 'Tip: $title',
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        icon: Icon(icon, color: c.link, size: 32),
                        title: Text(title),
                        content: Text(body),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 28, color: c.ink),
                        const Spacer(),
                        Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
