import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/family.dart' show OfflineException;
import '../app/providers.dart';
import '../data/local/care_repository.dart';
import '../data/local/database.dart' show ItemRow;
import '../l10n/generated/app_localizations.dart';
import 'today_screen.dart' show formatLocalTime;

/// Manual entry: a name, an optional strength, and daily reminder times.
/// Label scanning and other patterns come later (spec 8, 6.2).
class AddItemScreen extends ConsumerStatefulWidget {
  const AddItemScreen({super.key, this.onSave, this.editing});

  /// Changing the times of an existing medication on this phone. Name and
  /// strength are shown but not editable here.
  final (ItemRow, List<LocalTime>)? editing;

  /// Saves somewhere other than this phone (a family member adding for a
  /// parent). Null saves locally for this phone's patient.
  final Future<void> Function(NewItem item)? onSave;

  @override
  ConsumerState<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends ConsumerState<AddItemScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _strength = TextEditingController();
  late final List<LocalTime> _times = [
    ...?widget.editing?.$2,
    if (widget.editing == null) const LocalTime(8, 0),
  ];

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _name.text = editing.$1.displayName;
      _strength.text = editing.$1.strengthText ?? '';
    }
  }

  String? _timesError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _strength.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.editing == null ? l10n.addMedication : l10n.changeTimes,
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('nameField'),
              controller: _name,
              enabled: widget.editing == null,
              textCapitalization: TextCapitalization.words,
              maxLength: 120,
              decoration: InputDecoration(labelText: l10n.nameLabel),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.nameRequired : null,
            ),
            TextFormField(
              key: const Key('strengthField'),
              controller: _strength,
              enabled: widget.editing == null,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: l10n.strengthLabel,
                hintText: l10n.strengthHint,
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.timesLabel, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _times)
                  InputChip(
                    key: Key('time-$t'),
                    label: Text(formatLocalTime(context, t)),
                    deleteButtonTooltipMessage: l10n.removeTime(
                      formatLocalTime(context, t),
                    ),
                    onDeleted: () => setState(() => _times.remove(t)),
                  ),
              ],
            ),
            if (_timesError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _timesError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const Key('addTimeButton'),
                onPressed: _addTime,
                icon: const Icon(Icons.schedule),
                label: Text(l10n.addTime),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveButton'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addTime() async {
    final l10n = AppLocalizations.of(context);
    if (_times.length >= Schedule.maxTimesPerDay) {
      setState(() => _timesError = l10n.tooManyTimes);
      return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked == null) return;
    final t = LocalTime(picked.hour, picked.minute);
    setState(() {
      if (_times.contains(t)) {
        _timesError = l10n.timeExists;
      } else {
        _timesError = null;
        _times
          ..add(t)
          ..sort();
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validName = _form.currentState!.validate();
    if (_times.isEmpty) setState(() => _timesError = l10n.needOneTime);
    if (!validName || _times.isEmpty) return;
    setState(() => _saving = true);
    final item = NewItem(
      displayName: _name.text,
      strengthText: _strength.text,
      times: List.of(_times),
    );
    final editing = widget.editing;
    if (editing != null) {
      try {
        await ref
            .read(todayServiceProvider)
            .changeTimes(editing.$1.id, item.times, ref.read(clockProvider)());
        await afterChange(ref, l10n);
        if (mounted) Navigator.of(context).pop();
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    final onSave = widget.onSave;
    if (onSave != null) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await onSave(item);
        if (mounted) Navigator.of(context).pop();
      } on OfflineException {
        messenger.showSnackBar(SnackBar(content: Text(l10n.familyOffline)));
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    try {
      final repo = ref.read(repositoryProvider);
      final now = ref.read(clockProvider)();
      final patient = await ref.read(patientEnsurerProvider)();
      await repo.addItem(item, patient: patient, now: now);
      await afterChange(ref, l10n);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
