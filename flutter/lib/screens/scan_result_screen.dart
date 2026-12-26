import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/navigation/app_navigator.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatting.dart';
import '../core/widgets/bloom.dart';
import '../core/widgets/diagnosis_widgets.dart';
import '../data/models/detection_result.dart';

/// The diagnosis as tiles. Three outcomes share it: a disease, a healthy
/// plant, and a photo with no leaf in it.
///
/// Arguments: a [DetectionResult], or `(DetectionResult, String? plantName)`
/// when the scan was filed under one of the user's plants.
class ScanResultScreen extends StatelessWidget {
  const ScanResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final (result, plantName) = switch (args) {
      DetectionResult r => (r, null),
      (DetectionResult r, String? n) => (r, n),
      _ => (null, null),
    };
    if (result == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TopBar(),
                const SizedBox(height: 24),
                Text('That result is no longer available. Scan a plant to see a new one.',
                    style: AppTextStyles.body),
              ],
            ),
          ),
        ),
      );
    }
    return result.isIdentifiable
        ? _Report(result: result, plantName: plantName)
        : _NoLeaf(result: result);
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.children, this.trailing});

  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
            children: [
              TopBar(title: 'Diagnosis', trailing: trailing),
              for (final w in children) ...[const SizedBox(height: AppSpacing.gap), w],
            ],
          ),
        ),
      );
}

class _Report extends StatelessWidget {
  const _Report({required this.result, this.plantName});

  final DetectionResult result;
  final String? plantName;

  String get _copyText {
    final b = StringBuffer()
      ..writeln('PlantDoc result')
      ..writeln('${result.disease}${result.plant.isNotEmpty ? ' on ${result.plant}' : ''}')
      ..writeln('${result.confidencePercent}% AI confidence');
    if (result.treatment.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Treatment:');
      for (final t in result.treatment) {
        b.writeln('- $t');
      }
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final healthy = result.isHealthy;
    final when = formatRelativeTime(result.timestamp ?? DateTime.now());
    final meta = [
      if (result.plant.isNotEmpty) result.plant,
      when,
      if (plantName != null) plantName!,
    ].join(' · ');
    final next = DateTime.now().add(const Duration(days: 14));

    return _Page(
      trailing: CircleButton(
        tooltip: 'Copy result',
        icon: Icons.copy_rounded,
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: _copyText));
          if (context.mounted) showToast(context, 'Result copied');
        },
      ),
      children: [
        Tile(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.bg, width: 6),
                  boxShadow: [BoxShadow(color: c.line, spreadRadius: 2)],
                ),
                child: LeafPhoto(
                  path: result.imagePath,
                  plantType: result.plant,
                  size: 150,
                  semanticLabel: 'The leaf you scanned',
                ),
              ),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text(result.disease, textAlign: TextAlign.center, style: AppTextStyles.name),
              ),
              const SizedBox(height: 6),
              HealthStatusBadge(status: result.status),
              const SizedBox(height: 6),
              Text(meta, textAlign: TextAlign.center, style: AppTextStyles.k.copyWith(color: c.muted)),
            ],
          ),
        ),
        TwoUp(
          left: Tile(color: c.mint, child: ConfidenceIndicator(percent: result.confidencePercent)),
          right: healthy
              ? Tile(
                  color: c.lav,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Next check', style: AppTextStyles.k.copyWith(color: c.muted)),
                      Text('${next.day} ${formatDate(next).split(' ')[1]}', style: AppTextStyles.numberSmall),
                      Text('in 14 days', style: AppTextStyles.k.copyWith(color: c.muted)),
                    ],
                  ),
                )
              : Tile(color: c.peach, child: RiskLevelBar(level: result.riskLevel)),
        ),
        if (result.description.isNotEmpty || result.symptoms.isNotEmpty)
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.description.isNotEmpty) ...[
                  Text('About', style: AppTextStyles.title),
                  const SizedBox(height: 4),
                  Text(result.description, style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14, height: 1.45)),
                ],
                if (result.symptoms.isNotEmpty) ...[
                  if (result.description.isNotEmpty) const SizedBox(height: 12),
                  Text('Symptoms', style: AppTextStyles.title),
                  BulletList(items: result.symptoms),
                ],
              ],
            ),
          ),
        if (!healthy && result.treatment.isNotEmpty)
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Care steps', style: AppTextStyles.title),
                BulletList(items: result.treatment, numbered: true),
              ],
            ),
          ),
        if (result.prevention.isNotEmpty)
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(healthy ? 'Keep it that way' : 'Prevention', style: AppTextStyles.title),
                BulletList(items: result.prevention),
              ],
            ),
          ),
        if (result.meaningfulAlternatives.isNotEmpty)
          Tile(
            color: c.butter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Other possible matches', style: AppTextStyles.title),
                Text('Compare the symptoms before treating.', style: AppTextStyles.k.copyWith(color: c.muted)),
                const SizedBox(height: 6),
                for (final a in result.meaningfulAlternatives)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.plant.isEmpty ? a.disease : '${a.disease} · ${a.plant}',
                            style: AppTextStyles.label.copyWith(fontSize: 14),
                          ),
                        ),
                        Text('${a.confidencePercent}%', style: AppTextStyles.label.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            'An AI suggestion from one photo, not a confirmed diagnosis. For a valuable '
            'crop, check with an agricultural extension officer.',
            textAlign: TextAlign.center,
            style: AppTextStyles.small.copyWith(color: c.muted),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => AppNavigator.goToTab(context, AppNavigator.historyTab),
          icon: const Icon(Icons.menu_book_outlined, size: 20),
          label: const Text('Open history'),
        ),
      ],
    );
  }
}

/// The model's background class, shown as a way to try again. The raw class
/// name and its confidence are never shown.
class _NoLeaf extends StatelessWidget {
  const _NoLeaf({required this.result});

  final DetectionResult result;

  static const _tips = [
    'Fill the frame with one leaf',
    'Use daylight or bright, even light',
    'Keep the background plain',
    'Hold steady so the photo is sharp',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Page(
      children: [
        Tile(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              if (LeafPhoto.exists(result.imagePath))
                LeafPhoto(path: result.imagePath, size: 150, semanticLabel: 'Your photo')
              else
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.track),
                  child: Icon(Icons.image_not_supported_outlined, size: 48, color: c.muted),
                ),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text("We couldn't find a leaf", textAlign: TextAlign.center, style: AppTextStyles.name),
              ),
              const SizedBox(height: 6),
              const HealthStatusBadge(status: HealthStatus.unidentified),
              const SizedBox(height: 6),
              Text('Nothing was saved to your history.', style: AppTextStyles.k.copyWith(color: c.muted)),
            ],
          ),
        ),
        Tile(
          color: c.butter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('For the best result', style: AppTextStyles.title),
              const BulletList(items: _tips),
            ],
          ),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.pushReplacementNamed(context, '/scan'),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Scan again'),
        ),
      ],
    );
  }
}
