import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/drug.dart';
import '../../services/auth_service.dart';
import '../../services/drug_repository.dart';
import '../../services/id_generator.dart';
import '../../widgets/common.dart';
import 'product_detail_screen.dart';
import 'tag_write_sheet.dart';

/// Registers a new product (writing its tag first) or edits an existing one.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, required this.profile, this.existing});

  final AdminProfile profile;

  /// The product to edit, or null to register a new one.
  final Drug? existing;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final String _id = widget.existing?.id ?? IdGenerator().productId();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _manufacturer =
      TextEditingController(text: widget.existing?.manufacturer);
  late final _batch = TextEditingController(text: widget.existing?.batch);
  late DateTime? _expiry = widget.existing?.expiry;

  bool _lockTag = false;
  bool _saving = false;

  /// Set once the tag holds [_id], so a failed save can be retried without
  /// writing the tag again.
  bool _tagWritten = false;
  bool _expiryMissing = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    _manufacturer.dispose();
    _batch.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = _isEdit ? DateTime(2000) : today;
    var initial = _expiry ?? today.add(const Duration(days: 365));
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) {
      setState(() {
        _expiry = picked;
        _expiryMissing = false;
      });
    }
  }

  Drug _buildDrug() => Drug(
        id: _id,
        name: _name.text.trim(),
        manufacturer: _manufacturer.text.trim(),
        batch: _batch.text.trim(),
        expiry: _expiry,
      );

  Future<void> _save({required bool writeTag}) async {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() => _expiryMissing = _expiry == null);
    if (!valid || _expiry == null || _saving) return;

    final s = S.of(context);
    final repo = AppScope.of(context).drugs;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (!_isEdit && writeTag && !_tagWritten) {
      final written = await showTagWriteSheet(context, id: _id, lock: _lockTag);
      if (!written || !mounted) return;
      setState(() => _tagWritten = true);
    }

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await repo.updateDrug(_buildDrug());
        messenger.showSnackBar(SnackBar(content: Text(s.productUpdated)));
        navigator.pop();
      } else {
        await repo.createDrug(_buildDrug(), createdBy: widget.profile.email);
        messenger.showSnackBar(SnackBar(content: Text(s.productSaved)));
        navigator.pushReplacement(MaterialPageRoute(
          builder: (_) =>
              ProductDetailScreen(drugId: _id, profile: widget.profile),
        ));
      }
    } on DuplicateIdException {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(s.duplicateId)));
    } catch (e) {
      debugPrint('Saving product failed: $e');
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(
        content: Text(_tagWritten ? s.saveFailedTagWritten : s.saveFailed),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? s.editProduct : s.newProduct)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(Insets.lg),
            children: [
              // ---- Code ----
              SectionCard(
                child: Row(
                  children: [
                    Icon(Icons.qr_code_2, color: theme.colorScheme.primary),
                    const SizedBox(width: Insets.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.productCode, style: theme.textTheme.labelMedium),
                          SelectableText(
                            _id,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          if (!_isEdit)
                            Text(s.productCodeHelp, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Insets.lg),

              // ---- Fields ----
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: fieldDecoration(
                  context,
                  label: '${s.fieldName} *',
                  icon: Icons.medication_outlined,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.fieldRequired : null,
              ),
              const SizedBox(height: Insets.md),
              TextFormField(
                controller: _manufacturer,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: fieldDecoration(
                  context,
                  label: '${s.fieldManufacturer} *',
                  icon: Icons.factory_outlined,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.fieldRequired : null,
              ),
              const SizedBox(height: Insets.md),
              TextFormField(
                controller: _batch,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                decoration: fieldDecoration(
                  context,
                  label: s.fieldBatch,
                  icon: Icons.tag,
                  helper: s.optional,
                ),
              ),
              const SizedBox(height: Insets.md),
              SectionCard(
                onTap: _pickExpiry,
                color: theme.colorScheme.surfaceContainerHighest,
                child: Row(
                  children: [
                    Icon(
                      Icons.event,
                      color: _expiryMissing ? theme.colorScheme.error : null,
                    ),
                    const SizedBox(width: Insets.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.fieldExpiry} *', style: theme.textTheme.labelMedium),
                          Text(
                            _expiry == null ? s.pickDate : formatDate(context, _expiry),
                            style: theme.textTheme.titleMedium,
                          ),
                          if (_expiryMissing)
                            Text(
                              s.fieldRequired,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: theme.colorScheme.error),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.edit_calendar_outlined),
                  ],
                ),
              ),

              // ---- Tag options ----
              if (!_isEdit) ...[
                const SizedBox(height: Insets.md),
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    value: _lockTag,
                    onChanged: _tagWritten
                        ? null
                        : (v) => setState(() => _lockTag = v),
                    title: Text(s.lockTag),
                    subtitle: Text(s.lockTagHelp),
                  ),
                ),
              ],
              if (_tagWritten) ...[
                const SizedBox(height: Insets.md),
                NoticeBanner(
                  icon: Icons.check_circle,
                  color: colors.success,
                  message: s.tagWrittenNotSaved,
                ),
              ],

              const SizedBox(height: Insets.xl),
              if (_isEdit)
                FilledButton(
                  onPressed: _saving ? null : () => _save(writeTag: false),
                  child: _saving ? const _ButtonSpinner() : Text(s.saveChanges),
                )
              else ...[
                FilledButton.icon(
                  onPressed: _saving ? null : () => _save(writeTag: true),
                  icon: _saving
                      ? const _ButtonSpinner()
                      : Icon(_tagWritten ? Icons.save : Icons.nfc),
                  label: Text(_tagWritten ? s.saveProduct : s.writeTagAndSave),
                ),
                if (!_tagWritten) ...[
                  const SizedBox(height: Insets.sm),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _save(writeTag: false),
                    icon: const Icon(Icons.qr_code_2),
                    label: Text(s.saveQrOnly),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
}
