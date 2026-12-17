import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/family.dart' show OfflineException;
import '../app/providers.dart';
import '../data/local/care_repository.dart';
import '../data/local/database.dart' show ItemRow;
import '../l10n/generated/app_localizations.dart';
import 'today_screen.dart' show formatLocalTime;

/// Manual entry: a name, an optional strength, reminder times, which days,
/// and how insistent reminders are.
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

  /// Which days: every day, chosen weekdays, or every N days.
  var _pattern = SchedulePattern.dailyTimes;
  final _weekdays = <int>{};
  var _everyN = 2;
  String? _daysError;
  var _priority = Priority.normal;

  /// What the last label scan read, shown for review (spec 9.1 step 5).
  LabelDraft? _draft;

  /// As-needed limits, kept only when the label prints them.
  var _labelHours = false;
  var _hoursApart = 4;
  var _labelMax = false;
  var _maxPerDay = 4;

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
            if (widget.editing == null) ...[
              OutlinedButton.icon(
                key: const Key('scanLabel'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(_draft == null ? l10n.scanLabel : l10n.scanAgain),
                onPressed: _saving ? null : _scan,
              ),
              if (_draft case final draft?) _DraftCard(draft: draft),
              const SizedBox(height: 8),
            ],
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
            if (_pattern != SchedulePattern.asNeeded) ...[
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
            ],
            if (widget.editing == null) ..._repeatAndPriority(context, l10n),
            const SizedBox(height: 24),
          ],
        ),
      ),
      // Always in reach, however long the form gets.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            key: const Key('saveButton'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ),
      ),
    );
  }

  List<Widget> _repeatAndPriority(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return [
      const SizedBox(height: 24),
      Text(l10n.repeatLabel, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (pattern, label) in [
            (SchedulePattern.dailyTimes, l10n.repeatDaily),
            (SchedulePattern.weekly, l10n.repeatWeekdays),
            (SchedulePattern.everyNDays, l10n.repeatEveryFewDays),
            (SchedulePattern.asNeeded, l10n.repeatAsNeeded),
          ])
            ChoiceChip(
              key: Key('repeat-${pattern.name}'),
              label: Text(label),
              selected: _pattern == pattern,
              onSelected: (_) => setState(() {
                _pattern = pattern;
                _daysError = null;
              }),
            ),
        ],
      ),
      if (_pattern == SchedulePattern.weekly) ...[
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                key: Key('weekday-$d'),
                label: Text(weekdayName(locale, d)),
                selected: _weekdays.contains(d),
                onSelected: (on) => setState(() {
                  on ? _weekdays.add(d) : _weekdays.remove(d);
                  _daysError = null;
                }),
              ),
          ],
        ),
      ],
      if (_pattern == SchedulePattern.everyNDays) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton.outlined(
              key: const Key('fewerDays'),
              tooltip: l10n.fewerDays,
              onPressed: _everyN > 2 ? () => setState(() => _everyN--) : null,
              icon: const Icon(Icons.remove),
            ),
            const SizedBox(width: 12),
            Text(
              l10n.repeatEveryN(_everyN),
              key: const Key('everyN'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(width: 12),
            IconButton.outlined(
              key: const Key('moreDays'),
              tooltip: l10n.moreDays,
              onPressed: _everyN < 30 ? () => setState(() => _everyN++) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
      if (_pattern == SchedulePattern.asNeeded) ...[
        const SizedBox(height: 8),
        Text(l10n.whenNeededNoReminders, style: theme.textTheme.bodyLarge),
        CheckboxListTile(
          key: const Key('labelHours'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l10n.asNeededHoursToggle),
          value: _labelHours,
          onChanged: (v) => setState(() => _labelHours = v ?? false),
        ),
        if (_labelHours)
          _Stepper(
            valueKey: const Key('hoursApart'),
            text: l10n.asNeededHoursApart(_hoursApart),
            lessTooltip: l10n.fewerHours,
            moreTooltip: l10n.moreHours,
            onLess: _hoursApart > 1
                ? () => setState(() => _hoursApart--)
                : null,
            onMore: _hoursApart < 24
                ? () => setState(() => _hoursApart++)
                : null,
            lessKey: const Key('fewerHours'),
            moreKey: const Key('moreHours'),
          ),
        CheckboxListTile(
          key: const Key('labelMax'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l10n.asNeededMaxToggle),
          value: _labelMax,
          onChanged: (v) => setState(() => _labelMax = v ?? false),
        ),
        if (_labelMax)
          _Stepper(
            valueKey: const Key('maxPerDay'),
            text: l10n.asNeededMaxPerDay(_maxPerDay),
            lessTooltip: l10n.fewerDoses,
            moreTooltip: l10n.moreDoses,
            onLess: _maxPerDay > 1 ? () => setState(() => _maxPerDay--) : null,
            onMore: _maxPerDay < 12 ? () => setState(() => _maxPerDay++) : null,
            lessKey: const Key('fewerDoses'),
            moreKey: const Key('moreDoses'),
          ),
      ],
      if (_daysError != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _daysError!,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      if (_pattern != SchedulePattern.asNeeded) ...[
        const SizedBox(height: 24),
        Text(l10n.priorityLabel, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (priority, label) in [
              (Priority.normal, l10n.priorityNormal),
              (Priority.important, l10n.priorityImportant),
              (Priority.high, l10n.priorityHigh),
            ])
              ChoiceChip(
                key: Key('priority-${priority.name}'),
                label: Text(label),
                selected: _priority == priority,
                onSelected: (_) => setState(() => _priority = priority),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(l10n.priorityHint, style: theme.textTheme.bodyMedium),
      ],
    ];
  }

  /// Reads a label and fills in what it found. Everything stays editable;
  /// unclear timing is left for the person to choose (spec 9.5).
  Future<void> _scan() async {
    final text = await ref.read(labelScannerProvider).readLabel();
    if (text == null || !mounted) return;
    final draft = LabelParser.parse(text);
    setState(() {
      _draft = draft;
      if (draft.name != null) _name.text = draft.name!;
      if (draft.strength != null) _strength.text = draft.strength!;
      final timing = draft.timing;
      if (timing == null) return;
      if (timing.asNeeded) {
        _pattern = SchedulePattern.asNeeded;
        return;
      }
      final times = switch (timing) {
        ParsedTiming(:final timesPerDay?) => _spread[timesPerDay],
        ParsedTiming(:final everyNHours?)
            when 24 % everyNHours == 0 &&
                24 ~/ everyNHours <= Schedule.maxTimesPerDay =>
          Schedule.everyNHoursTimes(const LocalTime(8, 0), everyNHours)..sort(),
        _ => null,
      };
      if (times == null) return;
      _pattern = SchedulePattern.dailyTimes;
      _timesError = null;
      _times
        ..clear()
        ..addAll(times);
    });
  }

  /// Starting times for "N times a day"; the person adjusts them.
  static const _spread = {
    1: [LocalTime(8, 0)],
    2: [LocalTime(8, 0), LocalTime(20, 0)],
    3: [LocalTime(8, 0), LocalTime(14, 0), LocalTime(20, 0)],
    4: [LocalTime(8, 0), LocalTime(12, 0), LocalTime(16, 0), LocalTime(20, 0)],
  };

  Repeat get _repeat => switch (_pattern) {
    SchedulePattern.weekly => Repeat.weekdays({..._weekdays}),
    SchedulePattern.everyNDays => Repeat.everyNDays(_everyN),
    SchedulePattern.asNeeded => Repeat.asNeeded(
      minHoursApart: _labelHours ? _hoursApart : null,
      maxPerDay: _labelMax ? _maxPerDay : null,
    ),
    _ => const Repeat.daily(),
  };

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
    final asNeeded = _pattern == SchedulePattern.asNeeded;
    final noTimes = !asNeeded && _times.isEmpty;
    if (noTimes) setState(() => _timesError = l10n.needOneTime);
    final noDays = _pattern == SchedulePattern.weekly && _weekdays.isEmpty;
    if (noDays) setState(() => _daysError = l10n.needOneDay);
    if (!validName || noTimes || noDays) return;
    setState(() => _saving = true);
    final item = NewItem(
      displayName: _name.text,
      strengthText: _strength.text,
      times: asNeeded ? const [] : List.of(_times),
      repeat: _repeat,
      priority: _priority,
      directionsText: _draft?.directions,
      din: _draft?.din,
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

/// Short weekday name in [locale]; ISO weekday, Monday = 1.
String weekdayName(String locale, int isoWeekday) =>
    DateFormat.E(locale).format(DateTime(2024, 1, isoWeekday));

/// "[−] At least 4 hours apart [+]".
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.valueKey,
    required this.text,
    required this.lessTooltip,
    required this.moreTooltip,
    required this.onLess,
    required this.onMore,
    required this.lessKey,
    required this.moreKey,
  });
  final Key valueKey;
  final Key lessKey;
  final Key moreKey;
  final String text;
  final String lessTooltip;
  final String moreTooltip;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
    child: Row(
      children: [
        IconButton.outlined(
          key: lessKey,
          tooltip: lessTooltip,
          onPressed: onLess,
          icon: const Icon(Icons.remove),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            text,
            key: valueKey,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(width: 12),
        IconButton.outlined(
          key: moreKey,
          tooltip: moreTooltip,
          onPressed: onMore,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
  );
}

/// What the label said, verbatim, with a reminder to check (spec 9.1).
class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft});
  final LabelDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final nothing =
        draft.name == null &&
        draft.strength == null &&
        draft.directions == null;
    return Card(
      key: const Key('labelDraft'),
      margin: const EdgeInsets.only(top: 8),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: nothing
              ? [Text(l10n.scanNothing, style: theme.textTheme.bodyLarge)]
              : [
                  Text(l10n.scanFromLabel, style: theme.textTheme.titleMedium),
                  if (draft.directions case final directions?) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.scanDirections,
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      directions,
                      key: const Key('labelDirections'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (draft.timing == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.scanChooseTimes,
                          key: const Key('scanChooseTimes'),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    l10n.scanCheck,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}
