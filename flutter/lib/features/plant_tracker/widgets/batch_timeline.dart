import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatting.dart';
import '../models/plant_batch.dart';

/// Next reminder, past scans and the planting date, newest first. Past
/// reminders and all but the next upcoming one are left out: they are noise.
class BatchTimeline extends StatelessWidget {
  const BatchTimeline({super.key, required this.events});

  final List<BatchTimelineEvent> events;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final now = DateTime.now();
    final upcoming = events
        .where((e) => e.type == BatchTimelineType.reminder && e.occurredAt.isAfter(now))
        .toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final shown = [
      if (upcoming.isNotEmpty) upcoming.first,
      ...events.where((e) => e.type != BatchTimelineType.reminder),
    ];
    if (shown.isEmpty) {
      return Text('No entries yet.', style: AppTextStyles.k.copyWith(color: c.muted));
    }
    return Column(
      children: [
        for (final e in shown)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: switch (e.type) {
                      BatchTimelineType.reminder => c.butter,
                      _ => c.mint,
                    },
                  ),
                  child: Icon(
                    switch (e.type) {
                      BatchTimelineType.planted => Icons.eco_outlined,
                      BatchTimelineType.scan => Icons.photo_camera_outlined,
                      BatchTimelineType.reminder => Icons.notifications_none_rounded,
                    },
                    size: 16,
                    color: c.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (e.type) {
                          BatchTimelineType.scan => e.title ?? 'Disease scan',
                          _ => e.typeLabel,
                        },
                        style: AppTextStyles.label,
                      ),
                      Text(
                        e.type == BatchTimelineType.reminder
                            ? '${formatDate(e.occurredAt)} · upcoming'
                            : e.type == BatchTimelineType.scan
                                ? formatRelativeTime(e.occurredAt)
                                : formatDate(e.occurredAt),
                        style: AppTextStyles.k.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
