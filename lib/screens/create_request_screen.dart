import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import 'request_details_screen.dart';

class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({super.key});
  @override
  ConsumerState<CreateRequestScreen> createState() =>
      _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen>
    with RestorationMixin {
  final _formKey = GlobalKey<FormState>();
  final _category = RestorableTextEditingController();
  final _location = RestorableTextEditingController();
  final _name = RestorableTextEditingController();
  final _notes = RestorableTextEditingController();
  bool _saving = false;
  bool _discardConfirmed = false;
  bool _showingDiscardDialog = false;

  @override
  String? get restorationId => 'create_request_screen';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_category, 'category');
    registerForRestoration(_location, 'location');
    registerForRestoration(_name, 'customer_name');
    registerForRestoration(_notes, 'notes');
  }

  bool get _hasUnsavedChanges =>
      _category.value.text.trim().isNotEmpty ||
      _location.value.text.trim().isNotEmpty ||
      _name.value.text.trim().isNotEmpty ||
      _notes.value.text.trim().isNotEmpty;

  Future<void> _confirmDiscard() async {
    if (_showingDiscardDialog || !mounted) return;
    _showingDiscardDialog = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this request?'),
        content: const Text('Your unsaved information will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    _showingDiscardDialog = false;
    if (discard == true && mounted) {
      setState(() => _discardConfirmed = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  void _handleBack() {
    if (_hasUnsavedChanges) {
      _confirmDiscard();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _category.dispose();
    _location.dispose();
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(requestRepositoryProvider)
          .create(
            serviceCategory: _category.value.text,
            location: _location.value.text,
            customerName: _name.value.text,
            notes: _notes.value.text,
          );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request saved on this device.')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => RequestDetailsScreen(requestId: id)),
      );
      // A failed or unavailable network cannot affect the local save.
      ref.read(syncServiceProvider).syncAll();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save request: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !_hasUnsavedChanges || _discardConfirmed,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _hasUnsavedChanges) _confirmDiscard();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _saving ? null : _handleBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Create request'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Tell us what you need',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your request is saved on this device. It is not a confirmed booking. An official queue token will be issued only after server confirmation.',
                style: TextStyle(color: AppTheme.muted, height: 1.45),
              ),
              const SizedBox(height: 22),
              _field(_category, 'Service category', 'e.g. Hospital'),
              const SizedBox(height: 14),
              _field(_location, 'Service location', 'Enter location'),
              const SizedBox(height: 14),
              _field(_name, 'Customer name', 'Enter your name'),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('notes-field'),
                controller: _notes.value,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Additional notes (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving…' : 'Save request'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field(
    RestorableTextEditingController controller,
    String label,
    String hint,
  ) => TextFormField(
    controller: controller.value,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: label, hintText: hint),
    onChanged: (_) => setState(() {}),
    validator: (value) =>
        value == null || value.trim().isEmpty ? 'Required' : null,
  );
}
