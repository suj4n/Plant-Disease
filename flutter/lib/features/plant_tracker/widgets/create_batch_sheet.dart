import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_stats.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/bloom.dart';

/// Bottom sheet to add or edit a planting. Returns
/// `{'name': String, 'plantType': String, 'plantedDate': DateTime}` or null.
class CreateBatchSheet extends StatefulWidget {
  const CreateBatchSheet({
    super.key,
    this.initialName,
    this.initialPlantType,
    this.initialPlantedDate,
    this.title = 'Add a plant',
    this.submitLabel = 'Save plant',
  });

  final String? initialName;
  final String? initialPlantType;
  final DateTime? initialPlantedDate;
  final String title;
  final String submitLabel;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    String? initialName,
    String? initialPlantType,
    DateTime? initialPlantedDate,
    String title = 'Add a plant',
    String submitLabel = 'Save plant',
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: CreateBatchSheet(
          initialName: initialName,
          initialPlantType: initialPlantType,
          initialPlantedDate: initialPlantedDate,
          title: title,
          submitLabel: submitLabel,
        ),
      ),
    );
  }

  @override
  State<CreateBatchSheet> createState() => _CreateBatchSheetState();
}

class _CreateBatchSheetState extends State<CreateBatchSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.initialName ?? '');
  late String _plantType = widget.initialPlantType ?? AppStats.supportedCrops.first;
  late DateTime _plantedDate = widget.initialPlantedDate ?? DateTime.now();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _plantedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _plantedDate = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'name': _name.text.trim(),
      'plantType': _plantType,
      'plantedDate': _plantedDate,
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.page, 0, AppSpacing.page, AppSpacing.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppTextStyles.name.copyWith(fontSize: 22)),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. North field tomatoes',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Give this planting a name' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Crop', style: AppTextStyles.k.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (final crop in AppStats.supportedCrops)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: crop == AppStats.supportedCrops.last ? 0 : AppSpacing.xs),
                      child: _CropOption(
                        name: crop,
                        selected: _plantType == crop,
                        onTap: () => setState(() => _plantType = crop),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(AppSpacing.field),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Planted on',
                  suffixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                ),
                child: Text(DateFormat.yMMMd().format(_plantedDate),
                    style: AppTextStyles.body),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text("We'll remind you to scan it every 2 weeks.",
                style: AppTextStyles.small.copyWith(color: context.c.muted)),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(onPressed: _submit, child: Text(widget.submitLabel)),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropOption extends StatelessWidget {
  const _CropOption({required this.name, required this.selected, required this.onTap});

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? c.mint : c.tile,
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            border: Border.all(color: selected ? c.green : c.line, width: 2),
          ),
          child: Column(
            children: [
              CropAvatar(plantType: name, size: 46),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
