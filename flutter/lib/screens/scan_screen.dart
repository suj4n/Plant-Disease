import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/services/api_error.dart';
import '../core/services/api_service.dart';
import '../core/services/scan_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/bloom.dart';
import '../core/widgets/scan_frame_overlay.dart';
import '../features/plant_tracker/providers/plant_batch_provider.dart';

enum _Stage { initializing, framing, reviewing, analysing, cameraUnavailable }

/// Viewfinder → confirm the photo → analyse. Nothing is analysed without the
/// user confirming the photo, and every failure ends in a readable message.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _picker = ImagePicker();
  CameraController? _camera;
  _Stage _stage = _Stage.initializing;
  File? _photo;
  String? _cameraMessage;
  FlashMode _flash = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  /// Release the camera in the background and rebuild it on resume, so the app
  /// never holds the hardware across lifecycle changes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _camera;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _camera = null;
    } else if (state == AppLifecycleState.resumed && _stage == _Stage.framing) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return _failCamera('No camera was found on this device.');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _stage = _Stage.framing;
        _flash = FlashMode.off;
        _cameraMessage = null;
      });
    } on CameraException catch (e) {
      _failCamera(e.code == 'CameraAccessDenied'
          ? 'PlantDoc needs camera access to scan a leaf. You can still choose '
              'a photo from your gallery.'
          : 'The camera is unavailable right now. You can still choose a photo '
              'from your gallery.');
    } catch (_) {
      _failCamera('The camera could not be started. You can still choose a '
          'photo from your gallery.');
    }
  }

  void _failCamera(String message) {
    if (!mounted) return;
    setState(() {
      _stage = _Stage.cameraUnavailable;
      _cameraMessage = message;
    });
  }

  Future<void> _capture() async {
    final controller = _camera;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }
    try {
      await HapticFeedback.mediumImpact();
      final shot = await controller.takePicture();
      if (!mounted) return;
      setState(() {
        _photo = File(shot.path);
        _stage = _Stage.reviewing;
      });
    } catch (_) {
      _say("We couldn't take that photo. Please try again.");
    }
  }

  Future<void> _gallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _photo = File(picked.path);
        _stage = _Stage.reviewing;
      });
    } catch (_) {
      _say("We couldn't open your gallery. Please try again.");
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _camera;
    if (controller == null || !controller.value.isInitialized) return;
    final next = _flash == FlashMode.off ? FlashMode.torch : FlashMode.off;
    try {
      await controller.setFlashMode(next);
      if (mounted) setState(() => _flash = next);
    } catch (_) {
      _say('This device does not support the flash.');
    }
  }

  void _retake() => setState(() {
        _photo = null;
        _stage = _camera != null ? _Stage.framing : _Stage.cameraUnavailable;
      });

  Future<void> _analyse() async {
    final image = _photo;
    if (image == null || _stage == _Stage.analysing) return;
    setState(() => _stage = _Stage.analysing);
    // Set when the scan was started from one of the user's plants.
    final batchId = ModalRoute.of(context)?.settings.arguments as String?;
    final plants = context.read<PlantBatchProvider>();
    try {
      final result = await ApiService.detect(image);
      // Saved locally first, so a scan is never lost. A photo with no leaf is
      // not a diagnosis, so it is not stored.
      String? plantName;
      if (result.isIdentifiable) {
        await ScanStorage.saveResult(result, batchId: batchId);
        if (batchId != null) {
          await plants.recordScan(batchId,
              note: '${result.disease} · ${result.confidencePercent}%');
          plantName = plants.batches.where((b) => b.id == batchId).firstOrNull?.name;
        }
      }
      if (!mounted) return;
      await Navigator.pushReplacementNamed(context, '/result', arguments: (result, plantName));
    } catch (e) {
      if (!mounted) return;
      setState(() => _stage = _Stage.reviewing);
      _say(ApiError.from(e).message);
    }
  }

  void _say(String message) => showToast(context, message);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final busy = _stage == _Stage.analysing;
    final tip = switch (_stage) {
      _Stage.reviewing => 'Is the leaf sharp and filling the frame?',
      _Stage.analysing => 'Reading the leaf…',
      _ => 'Fill the frame with one leaf',
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: Colors.black, child: _viewfinder()),
                  if (_stage != _Stage.initializing && _stage != _Stage.cameraUnavailable)
                    const ScanFrameOverlay(),
                  if (busy) const _Analysing(),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          _DarkCircle(
                            icon: Icons.arrow_back_rounded,
                            label: _stage == _Stage.reviewing ? 'Retake' : 'Back',
                            onTap: busy
                                ? null
                                : _stage == _Stage.reviewing
                                    ? _retake
                                    : () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(tip,
                                  maxLines: 2,
                                  style: AppTextStyles.k.copyWith(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                  child: _controls(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewfinder() {
    switch (_stage) {
      case _Stage.initializing:
        return const Center(child: CircularProgressIndicator(color: Colors.white));
      case _Stage.cameraUnavailable:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.no_photography_outlined, size: 40, color: Colors.white),
                const SizedBox(height: 12),
                Text(_cameraMessage ?? 'The camera is unavailable.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(color: Colors.white)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _initCamera,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try the camera again'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 2),
                  ),
                ),
              ],
            ),
          ),
        );
      case _Stage.reviewing:
      case _Stage.analysing:
        final photo = _photo;
        return photo == null
            ? const SizedBox.shrink()
            : Image.file(photo, fit: BoxFit.cover, semanticLabel: 'Your leaf photo');
      case _Stage.framing:
        final controller = _camera;
        if (controller == null || !controller.value.isInitialized) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        // Fill the frame without distorting the sensor's aspect ratio.
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.previewSize?.height ?? 1080,
            height: controller.value.previewSize?.width ?? 1920,
            child: CameraPreview(controller),
          ),
        );
    }
  }

  Widget _controls() {
    return switch (_stage) {
      _Stage.analysing => const SizedBox(height: 80),
      _Stage.reviewing => SizedBox(
          height: 80,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _retake,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  label: const FittedBox(child: Text('Retake')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _analyse,
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: const FittedBox(child: Text('Use this photo')),
                ),
              ),
            ],
          ),
        ),
      _ => Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _RoundButton(
              icon: Icons.photo_library_outlined,
              label: 'Choose from gallery',
              onTap: _gallery,
            ),
            _ShutterButton(onTap: _stage == _Stage.framing ? _capture : null),
            _RoundButton(
              icon: _flash == FlashMode.off ? Icons.flash_off_rounded : Icons.flash_on_rounded,
              label: _flash == FlashMode.off ? 'Turn flash on' : 'Turn flash off',
              on: _flash != FlashMode.off,
              onTap: _stage == _Stage.framing ? _toggleFlash : null,
            ),
          ],
        ),
    };
  }
}

class _Analysing extends StatelessWidget {
  const _Analysing();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF141E18).withValues(alpha: 0.62),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 44,
              child: CircularProgressIndicator(strokeWidth: 4, color: Colors.white),
            ),
            const SizedBox(height: 14),
            Text('Analysing your plant…', style: AppTextStyles.bar.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _DarkCircle extends StatelessWidget {
  const _DarkCircle({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        tooltip: label,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black.withValues(alpha: 0.55),
          foregroundColor: Colors.white,
          fixedSize: const Size(44, 44),
        ),
        icon: Icon(icon),
      );
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Capture photo',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Capture photo',
        child: InkResponse(
          onTap: onTap,
          radius: 44,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: enabled ? c.green : c.track,
              border: Border.all(color: c.mint, width: 5),
            ),
            child: Icon(Icons.photo_camera_outlined, color: enabled ? c.onGreen : c.muted, size: 30),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap, this.on = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return IconButton(
      onPressed: onTap,
      tooltip: label,
      iconSize: 24,
      style: IconButton.styleFrom(
        fixedSize: const Size(54, 54),
        backgroundColor: on ? c.butter : c.tile,
        foregroundColor: c.ink,
        side: BorderSide(color: c.line, width: 2),
      ),
      icon: Icon(icon),
    );
  }
}
