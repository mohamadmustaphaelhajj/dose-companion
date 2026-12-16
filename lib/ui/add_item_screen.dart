import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../data/local/care_repository.dart';
import '../l10n/generated/app_localizations.dart';
import 'locale.dart';
import 'today_screen.dart' show formatLocalTime;

/// Manual entry: a name, an optional strength, and daily reminder times.
/// Label scanning and other patterns come later (spec 8, 6.2).
class AddItemScreen extends ConsumerStatefulWidget {
  const AddItemScreen({super.key});

  @override
  ConsumerState<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends ConsumerState<AddItemScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _strength = TextEditingController();
  final List<LocalTime> _times = [const LocalTime(8, 0)];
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
      appBar: AppBar(title: Text(l10n.addMedication)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('nameField'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              maxLength: 120,
              decoration: InputDecoration(labelText: l10n.nameLabel),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.nameRequired : null,
            ),
            TextFormField(
              key: const Key('strengthField'),
              controller: _strength,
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
    try {
      final repo = ref.read(repositoryProvider);
      final now = ref.read(clockProvider)();
      final patient = await repo.ensurePatient(
        displayName: l10n.meName,
        language: ref.read(localeProvider).languageCode,
        timeZone: await ref.read(deviceZoneProvider)(),
        now: now,
      );
      await repo.addItem(
        NewItem(
          displayName: _name.text,
          strengthText: _strength.text,
          times: List.of(_times),
        ),
        patient: patient,
        now: now,
      );
      ref.invalidate(todayProvider);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
