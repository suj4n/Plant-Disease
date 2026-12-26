import 'package:flutter/material.dart';

import '../core/navigation/app_navigator.dart';
import '../core/navigation/main_shell.dart';
import '../core/services/scan_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatting.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/bloom.dart';
import '../core/widgets/scan_activity_tile.dart';
import '../core/widgets/state_views.dart';
import '../data/models/detection_result.dart';
import 'plant_tracker_screen.dart' show PlantsHistorySwitch;

enum HistoryFilter { all, healthy, diseased }

/// Every saved scan, grouped by day, searchable and filterable. All of it runs
/// over the local list, so it works offline.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _all = const [];
  ViewStatus _status = ViewStatus.loading;
  HistoryFilter _filter = HistoryFilter.all;
  String _query = '';

  final _shell = MainShell.current;

  @override
  void initState() {
    super.initState();
    _load();
    _shell?.scansChanged.addListener(_load);
  }

  @override
  void dispose() {
    _shell?.scansChanged.removeListener(_load);
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final scans = await ScanStorage.getAll();
    if (!mounted) return;
    setState(() {
      _all = scans;
      _status = scans.isEmpty ? ViewStatus.empty : ViewStatus.ready;
    });
  }

  List<Map<String, dynamic>> get _visible {
    final q = _query.trim().toLowerCase();
    return _all.where((s) {
      final healthy = s['isHealthy'] == true;
      final keep = switch (_filter) {
        HistoryFilter.all => true,
        HistoryFilter.healthy => healthy,
        HistoryFilter.diseased => !healthy,
      };
      if (!keep) return false;
      if (q.isEmpty) return true;
      return '${s['disease'] ?? ''} ${s['plant'] ?? ''}'.toLowerCase().contains(q);
    }).toList();
  }

  void _resetFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _filter = HistoryFilter.all;
    });
  }

  Future<void> _confirmClear() async {
    final ok = await confirmDialog(
      context,
      title: 'Clear all scans?',
      message: 'This permanently removes every saved diagnosis from this phone. It cannot be undone.',
      confirm: 'Clear all',
      destructive: true,
    );
    if (!ok) return;
    await ScanStorage.clearAll();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final visible = _visible;
    final count = _all.length;

    return AppShell(
      onRefresh: _load,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
            sliver: SliverList.list(
              children: [
                PageTitle(
                  title: 'History',
                  subtitle: count == 0
                      ? 'Your diagnoses will appear here'
                      : '$count ${count == 1 ? 'entry' : 'entries'} on this phone',
                  trailing: count == 0
                      ? null
                      : CircleButton(
                          tooltip: 'Clear all scans',
                          icon: Icons.delete_outline_rounded,
                          onTap: _confirmClear,
                        ),
                ),
                const SizedBox(height: 14),
                const PlantsHistorySwitch(plants: false),
                if (count > 0) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search disease or crop',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      border: _pill(c.field),
                      enabledBorder: _pill(c.field),
                      focusedBorder: _pill(c.green),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _FilterChips(selected: _filter, onChanged: (f) => setState(() => _filter = f)),
                ],
                const SizedBox(height: 14),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.page, 0, AppSpacing.page, AppSpacing.navClearance),
            sliver: _body(visible),
          ),
        ],
      ),
    );
  }

  static OutlineInputBorder _pill(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: color, width: 2),
      );

  void _open(Map<String, dynamic> s) => Navigator.pushNamed(
        context,
        '/result',
        arguments: DetectionResult.fromStorageJson(s),
      );

  Widget _body(List<Map<String, dynamic>> visible) {
    if (_status == ViewStatus.loading) {
      return const SliverToBoxAdapter(child: LoadingState(rows: 5));
    }
    if (_all.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'No scans yet',
          message: 'Scan a leaf and the diagnosis is saved here, on this phone.',
          actionLabel: 'Scan a leaf',
          onAction: () => AppNavigator.goToScan(context),
        ),
      );
    }
    if (visible.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No matches',
          message: _query.isNotEmpty ? 'Nothing matches "$_query".' : 'No scans in this group yet.',
          actionLabel: 'Show all',
          onAction: _resetFilters,
        ),
      );
    }

    // Group by calendar day, newest first (storage order is newest first).
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final s in visible) {
      groups.putIfAbsent(_dayLabel(s['timestamp']), () => []).add(s);
    }
    final days = groups.entries.toList();
    final c = context.c;

    // A builder, so only the days on screen are built, however long the log.
    return SliverList.builder(
      itemCount: days.length,
      itemBuilder: (context, i) => Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Semantics(
                header: true,
                child: Text(days[i].key.toUpperCase(), style: AppTextStyles.day.copyWith(color: c.muted)),
              ),
            ),
            Tile(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (var j = 0; j < days[i].value.length; j++) ...[
                    if (j > 0) Divider(color: c.line),
                    Builder(builder: (_) {
                      final s = days[i].value[j];
                      return ScanActivityTile(
                        title: s['disease']?.toString() ?? 'Unknown',
                        plant: s['plant']?.toString(),
                        subtitle: _timeOf(s['timestamp']),
                        confidence: confidencePercentOf(s['confidence']),
                        isHealthy: s['isHealthy'] == true,
                        isIdentifiable: s['isIdentifiable'] as bool? ?? true,
                        imagePath: s['imagePath'] as String?,
                        onTap: () => _open(s),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dayLabel(Object? raw) {
    final t = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (t == null) return 'Undated';
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(t.year, t.month, t.day))
        .inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return formatDate(t);
  }

  static String _timeOf(Object? raw) {
    final t = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (t == null) return '';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'am' : 'pm'}';
  }
}

/// All / Healthy / Diseased chips.
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onChanged});

  final HistoryFilter selected;
  final ValueChanged<HistoryFilter> onChanged;

  static const _labels = {
    HistoryFilter.all: 'All',
    HistoryFilter.healthy: 'Healthy',
    HistoryFilter.diseased: 'Diseased',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in _labels.entries)
          Semantics(
            button: true,
            selected: selected == e.key,
            excludeSemantics: true,
            label: e.value,
            child: Material(
              color: selected == e.key ? c.ink : c.tile,
              shape: StadiumBorder(side: BorderSide(color: selected == e.key ? c.ink : c.field, width: 2)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(e.key),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  child: Text(e.value,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 13.5,
                        color: selected == e.key ? c.bg : c.muted,
                      )),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
