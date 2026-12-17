import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/family.dart' show OfflineException;
import '../app/providers.dart';
import '../scan/label_scanner.dart';
import '../scan/live_label_reader.dart';
import 'live_scan_screen.dart';
import '../data/local/care_repository.dart';
import '../data/local/database.dart' show ItemRow;
import '../l10n/generated/app_localizations.dart';
import 'mark_photo_screen.dart';
import 'today_screen.dart' show formatLocalTime, showReadFailure;

/// Manual entry: a name, an optional strength, reminder times, which days,
/// and how insistent reminders are.
/// Label scanning and other patterns come later (spec 8, 6.2).
class AddItemScreen extends ConsumerStatefulWidget {
  const AddItemScreen({super.key, this.onSave, this.editing});

  /// Changing the times of an existing medication on this phone, with its
  /// current schedule. Name and strength are shown but not editable here.
  final (ItemRow, Schedule)? editing;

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
    ...?widget.editing?.$2.times,
    if (widget.editing == null) const LocalTime(8, 0),
  ];

  /// How often comes from the label (spec 6.8): times can move, but doses
  /// can't be added or removed and the spacing must hold.
  late var _locked = widget.editing?.$2.lockedPattern ?? false;

  /// For a label that says "every N hours": moving one time moves them all.
  late int? _everyHours = widget.editing?.$2.intervalHours;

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

  /// What Health Canada lists for the label's DIN, as a hint (spec 9.1
  /// step 3). Null while unknown, offline or not looked up.
  DinProduct? _din;
  var _dinLooking = false;

  /// Prescription, or vitamin/supplement (spec 9.2).
  var _kind = 'prescription';
  bool get _vitamin => _kind == 'vitamin';

  /// Words read from a vitamin bottle photo, and the ones tapped, in the
  /// order tapped. Only the tapped ones are saved.
  var _words = const <String>[];
  final _tapped = <String>[];
  String? _wordsError;

  /// The name as read from a line the person marked on a photo.
  String? _markedName;
  String? _markedStrength;

  /// How the phone read a highlighted name, kept as an alias when the
  /// person corrected it, so bottle checks still match that reading.
  String? _markedRead;

  /// Once the person types a name, tapping words no longer fills it.
  var _nameTyped = false;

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
              Text(l10n.kindLabel, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (kind, label) in [
                    ('prescription', l10n.kindPrescription),
                    ('vitamin', l10n.kindVitamin),
                  ])
                    ChoiceChip(
                      key: Key('kind-$kind'),
                      label: Text(label),
                      selected: _kind == kind,
                      onSelected: (_) => _setKind(kind),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('scanLabel'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(
                  _draft != null || _words.isNotEmpty
                      ? l10n.scanAgain
                      : _vitamin
                      ? l10n.scanBottle
                      : l10n.scanLabel,
                ),
                onPressed: _saving ? null : _scan,
              ),
              if ((_draft != null || _words.isNotEmpty) &&
                  _sides.length < _maxSides)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    key: const Key('scanMore'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.flip_outlined),
                    label: Text(l10n.scanAnotherSide(_sides.length)),
                    onPressed: _saving ? null : () => _scan(another: true),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('markOnPhoto'),
                  icon: const Icon(Icons.highlight_alt),
                  label: Text(l10n.markOnPhoto),
                  onPressed: _saving ? null : _markOnPhoto,
                ),
              ),
              if (_draft case final draft?)
                _DraftCard(
                  draft: draft,
                  din: _din,
                  dinLooking: _dinLooking,
                  strength: _strength.text,
                  name: _name.text,
                ),
              if (_vitamin && _words.isNotEmpty)
                _WordsCard(
                  words: _words,
                  tapped: _tapped,
                  error: _wordsError,
                  onTap: _toggleWord,
                ),
              const SizedBox(height: 8),
            ],
            TextFormField(
              key: const Key('nameField'),
              controller: _name,
              enabled: widget.editing == null,
              textCapitalization: TextCapitalization.words,
              maxLength: 120,
              decoration: _highlight(
                InputDecoration(labelText: l10n.nameLabel),
                _source(_name.text, _markedName, _draft?.name),
              ),
              onChanged: (_) => setState(() => _nameTyped = true),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.nameRequired : null,
            ),
            TextFormField(
              key: const Key('strengthField'),
              controller: _strength,
              // Re-check the DIN hint as the strength is corrected.
              onChanged: (_) => setState(() {}),
              enabled: widget.editing == null,
              maxLength: 80,
              decoration: _highlight(
                InputDecoration(
                  labelText: l10n.strengthLabel,
                  hintText: l10n.strengthHint,
                ),
                _source(_strength.text, _markedStrength, _draft?.strength),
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
                      tooltip: l10n.moveTime(formatLocalTime(context, t)),
                      onPressed: () => _moveTime(t),
                      deleteButtonTooltipMessage: l10n.removeTime(
                        formatLocalTime(context, t),
                      ),
                      onDeleted: _locked
                          ? null
                          : () => setState(() => _times.remove(t)),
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
              if (_locked)
                _LockedCard(
                  howOften: _everyHours != null
                      ? l10n.lockedEveryHours(_everyHours!)
                      : l10n.lockedTimesPerDay(_times.length),
                  explain: widget.editing == null
                      ? l10n.lockedExplain
                      : l10n.lockedExplainEdit,
                  onUnlock: widget.editing == null
                      ? () => setState(() {
                          _locked = false;
                          _everyHours = null;
                          _pattern = SchedulePattern.dailyTimes;
                          _timesError = null;
                        })
                      : null,
                )
              else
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
      if (!_locked) ...[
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
                onPressed: _everyN < 30
                    ? () => setState(() => _everyN++)
                    : null,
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
              onLess: _maxPerDay > 1
                  ? () => setState(() => _maxPerDay--)
                  : null,
              onMore: _maxPerDay < 12
                  ? () => setState(() => _maxPerDay++)
                  : null,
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
      ],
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
  void _setKind(String kind) => setState(() {
    _kind = kind;
    _markedName = null;
    _markedStrength = null;
    _markedRead = null;
    _sides.clear();
    _draft = null;
    _din = null;
    _dinLooking = false;
    _words = const [];
    _tapped.clear();
    _wordsError = null;
    _locked = false;
    _everyHours = null;
    if (_pattern == SchedulePattern.everyNHours) {
      _pattern = SchedulePattern.dailyTimes;
    }
  });

  void _toggleWord(String word) => setState(() {
    if (!_tapped.remove(word)) _tapped.add(word);
    _wordsError = null;
    if (!_nameTyped) _name.text = _tapped.join(' ');
  });

  /// Asks Health Canada about the label's DIN. Fills only empty fields, and
  /// only says something when the strengths disagree; never blocks saving.
  Future<void> _lookUpDin(String din) async {
    setState(() => _dinLooking = true);
    final product = await ref.read(dinLookupProvider).lookup(din);
    if (!mounted || _draft?.din != din) return;
    setState(() {
      _dinLooking = false;
      _din = product;
      if (product == null) return;
      if (_name.text.trim().isEmpty && product.names.isNotEmpty) {
        _name.text = product.names.first;
      }
      final only = product.onlyStrength;
      if (_strength.text.trim().isEmpty && only != null) _strength.text = only;
    });
  }

  /// The live camera first, filling in once two frames agree (spec 9.1
  /// step 1); a single photo when asked for or when the camera can't start.
  /// Null when the person goes back.
  Future<String?> _readText() async {
    LiveScanOutcome? outcome;
    try {
      final session = await ref
          .read(liveLabelReaderProvider)
          .open(front: false);
      if (!mounted) {
        await session.close();
        return null;
      }
      outcome = await Navigator.of(context).push<LiveScanOutcome>(
        MaterialPageRoute(
          builder: (_) => LiveScanScreen(session: session, vitamin: _vitamin),
        ),
      );
    } on CameraStartException {
      outcome = const LiveScanPhoto();
    }
    return switch (outcome) {
      null => null,
      LiveScanText(:final text) => text,
      LiveScanPhoto() => ref.read(labelScannerProvider).readLabel(),
    };
  }

  /// Reads a label. With [another], the photo is another side of the same
  /// bottle (wrapped text, spec 9.1 step 1): its text is read together with
  /// the earlier sides, and fields the person already has are kept.
  Future<void> _scan({bool another = false}) async {
    final String? text;
    try {
      text = await _readText();
    } on LabelReadException catch (e) {
      if (mounted) showReadFailure(context, e);
      return;
    }
    if (text == null || !mounted) return;
    final before = _draft;
    final wordsBefore = _words.length;
    _useText(text, another: another);
    if (another && _nothingNew(before, wordsBefore)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('sideNoChange'),
          content: Text(AppLocalizations.of(context).scanSideNoChange),
        ),
      );
    }
  }

  /// Whether another side of the label added nothing to what was read.
  bool _nothingNew(LabelDraft? before, int wordsBefore) {
    if (_vitamin) return _words.length == wordsBefore;
    final now = _draft;
    return before != null &&
        now != null &&
        now.name == before.name &&
        now.strength == before.strength &&
        // Later sides can run on into the directions; only directions where
        // there were none count as new.
        (before.directions != null || now.directions == null) &&
        now.din == before.din &&
        _sameTiming(before.timing, now.timing);
  }

  /// Says where a filled field came from, until the person changes it, so
  /// they know to check it (spec 9.5).
  String? _source(String text, String? marked, String? read) {
    final t = text.trim();
    if (t.isEmpty) return null;
    final l10n = AppLocalizations.of(context);
    if (t == marked) return l10n.fromMarkedLine;
    if (t == read) return l10n.fromLabelCheck;
    return null;
  }

  InputDecoration _highlight(InputDecoration decoration, String? source) {
    if (source == null) return decoration;
    final colors = Theme.of(context).colorScheme;
    return decoration.copyWith(
      helperText: source,
      filled: true,
      fillColor: colors.primaryContainer.withValues(alpha: 0.5),
      prefixIcon: const Icon(Icons.document_scanner_outlined),
    );
  }

  /// Fills the form from the text of one side of the label.
  void _useText(String text, {required bool another}) {
    if (!another) _sides.clear();
    _sides.add(text);
    final combined = _sides.join('\n');
    if (_vitamin) {
      // Vitamins keep a free-form schedule (spec 6.8); the photo only offers
      // words to tap (spec 9.2).
      setState(() {
        _words = LabelMatcher.tokenCandidates(combined);
        if (another) {
          _tapped.retainWhere(_words.contains);
        } else {
          _tapped.clear();
          if (!_nameTyped) _name.text = '';
        }
        _wordsError = null;
      });
      return;
    }
    final before = _draft;
    final draft = LabelParser.parse(combined);
    if (draft.din case final din? when !another || din != before?.din) {
      unawaited(_lookUpDin(din));
    }
    if (another && before != null) {
      setState(() {
        _draft = draft;
        // Fill only what is empty or still as the earlier sides read it.
        if (_keep(_name.text, before.name) && draft.name != null) {
          _name.text = draft.name!;
        }
        if (_keep(_strength.text, before.strength) && draft.strength != null) {
          _strength.text = draft.strength!;
        }
      });
      if (_sameTiming(before.timing, draft.timing)) return;
    }
    setState(() {
      _draft = draft;
      if (!another) _din = null;
      _locked = false;
      _everyHours = null;
      if (_pattern == SchedulePattern.everyNHours) {
        _pattern = SchedulePattern.dailyTimes;
      }
      if (!another) {
        if (draft.name != null) _name.text = draft.name!;
        if (draft.strength != null) _strength.text = draft.strength!;
      }
      final timing = draft.timing;
      if (timing == null) return;
      if (timing.asNeeded) {
        _pattern = SchedulePattern.asNeeded;
        return;
      }
      final hours = timing.everyNHours;
      final times = switch (timing) {
        ParsedTiming(:final timesPerDay?) => _spread[timesPerDay],
        ParsedTiming(everyNHours: final n?)
            when 24 % n == 0 && 24 ~/ n <= Schedule.maxTimesPerDay =>
          Schedule.everyNHoursTimes(const LocalTime(8, 0), n)..sort(),
        _ => null,
      };
      if (times == null) return;
      // The label decides how often (spec 6.8); the person picks the times.
      _locked = true;
      _everyHours = hours;
      _pattern = hours != null
          ? SchedulePattern.everyNHours
          : SchedulePattern.dailyTimes;
      _timesError = null;
      _times
        ..clear()
        ..addAll(times);
    });
  }

  /// A field may be refilled from another side when the person hasn't
  /// changed it from what the earlier sides read.
  static bool _keep(String field, String? earlier) =>
      field.trim().isEmpty || field.trim() == (earlier ?? '').trim();

  static bool _sameTiming(ParsedTiming? a, ParsedTiming? b) =>
      a?.timesPerDay == b?.timesPerDay &&
      a?.everyNHours == b?.everyNHours &&
      (a?.asNeeded ?? false) == (b?.asNeeded ?? false);

  /// Up to four photos of one label, held in memory only while adding.
  final _sides = <String>[];
  static const _maxSides = 4;

  /// Starting times for "N times a day"; the person adjusts them.
  static const _spread = {
    1: [LocalTime(8, 0)],
    2: [LocalTime(8, 0), LocalTime(20, 0)],
    3: [LocalTime(8, 0), LocalTime(14, 0), LocalTime(20, 0)],
    4: [LocalTime(8, 0), LocalTime(12, 0), LocalTime(16, 0), LocalTime(20, 0)],
  };

  Repeat get _repeat => switch (_pattern) {
    SchedulePattern.everyNHours => Repeat.everyNHours(_everyHours!),
    SchedulePattern.weekly => Repeat.weekdays({..._weekdays}),
    SchedulePattern.everyNDays => Repeat.everyNDays(_everyN),
    SchedulePattern.asNeeded => Repeat.asNeeded(
      minHoursApart: _labelHours ? _hoursApart : null,
      maxPerDay: _labelMax ? _maxPerDay : null,
    ),
    _ => const Repeat.daily(),
  };

  /// Moves one time. Under a label's "every N hours" every time moves with
  /// it; under "N times a day" the label's spacing must still hold.
  Future<void> _moveTime(LocalTime from) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: from.hour, minute: from.minute),
    );
    if (picked == null || !mounted) return;
    final to = LocalTime(picked.hour, picked.minute);
    if (to == from) return;
    final hours = _locked ? _everyHours : null;
    final next = hours != null
        ? (Schedule.everyNHoursTimes(to, hours)..sort())
        : ([..._times.where((t) => t != from), to]..sort());
    setState(() {
      if (hours == null && _times.contains(to)) {
        _timesError = l10n.timeExists;
        return;
      }
      if (_locked && hours == null) {
        final minimum = Schedule.lockedSpacing(
          SchedulePattern.dailyTimes,
          next.length,
        );
        if (minimum != null && Schedule.gapBelow(next, minimum) != null) {
          _timesError = l10n.lockedTooClose(minimum.inHours);
          return;
        }
      }
      _timesError = null;
      _times
        ..clear()
        ..addAll(next);
    });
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

  /// "Mark it on a photo" (owner's design): one photo per step, the name
  /// first, then the strength (a curved label may need two angles); a
  /// vitamin has one step for its words. In each, the person highlights the
  /// text with a finger, the phone reads only that area, and they confirm.
  /// Nothing is highlighted for them. Photos stay in memory only.
  Future<void> _markOnPhoto() async {
    final l10n = AppLocalizations.of(context);
    final scanner = ref.read(labelScannerProvider);
    final steps = _vitamin
        ? const [MarkStep.words]
        : const [MarkStep.name, MarkStep.strength];
    for (final (i, step) in steps.indexed) {
      final title = l10n.markStepOf(i + 1, steps.length);
      while (true) {
        final go = await _askForPhoto(step, title);
        if (!mounted || go == null) return;
        if (!go) break; // Skipped.
        final LabelPhoto? photo;
        try {
          photo = await scanner.takePhoto();
        } on LabelReadException catch (e) {
          if (mounted) showReadFailure(context, e);
          return;
        }
        if (photo == null) continue; // Camera closed: ask again.
        if (!mounted) {
          unawaited(photo.dispose());
          return;
        }
        final outcome = await Navigator.of(context).push<AreaOutcome>(
          MaterialPageRoute(
            builder: (_) => HighlightScreen(
              photo: photo!,
              step: step,
              scanner: scanner,
              title: title,
            ),
          ),
        );
        if (!mounted) return;
        switch (outcome) {
          case null:
            return; // Back: stop here, keep what was confirmed.
          case AreaRetake():
            continue;
          case AreaConfirmed():
            _useMarked(step, outcome);
        }
        break;
      }
    }
  }

  /// Before each photo, says what it should show. True to take it, false
  /// to skip this step (the strength only), null to stop.
  Future<bool?> _askForPhoto(MarkStep step, String title) {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(switch (step) {
          MarkStep.name => l10n.markNamePhoto,
          MarkStep.strength => l10n.markStrengthPhoto,
          MarkStep.words => l10n.markWordsPhoto,
        }),
        actions: [
          TextButton(
            key: const Key('markStop'),
            onPressed: () => Navigator.of(c).pop(),
            child: Text(l10n.cancel),
          ),
          if (step == MarkStep.strength)
            TextButton(
              key: const Key('markSkip'),
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(l10n.skipButton),
            ),
          FilledButton(
            key: const Key('markTakePhoto'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l10n.markTakePhoto),
          ),
        ],
      ),
    );
  }

  void _useMarked(MarkStep step, AreaConfirmed marked) => setState(() {
    switch (step) {
      case MarkStep.name:
        final name = markedName(marked.text);
        _name.text = name;
        _nameTyped = true;
        _markedName = name;
        _markedRead = markedName(marked.read);
      case MarkStep.strength:
        final strength = markedStrength(marked.text);
        _strength.text = strength;
        _markedStrength = strength;
      case MarkStep.words:
        final words = markedWords(marked.text);
        _words = [
          ..._words,
          for (final w in words)
            if (!_words.contains(w)) w,
        ];
        for (final w in words) {
          if (!_tapped.contains(w)) _tapped.add(w);
        }
        _wordsError = null;
        if (!_nameTyped) _name.text = _tapped.join(' ');
    }
  });

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validName = _form.currentState!.validate();
    final asNeeded = _pattern == SchedulePattern.asNeeded;
    final noTimes = !asNeeded && _times.isEmpty;
    if (noTimes) setState(() => _timesError = l10n.needOneTime);
    final noDays = _pattern == SchedulePattern.weekly && _weekdays.isEmpty;
    if (noDays) setState(() => _daysError = l10n.needOneDay);
    final noWords = _vitamin && _words.isNotEmpty && _tapped.isEmpty;
    if (noWords) setState(() => _wordsError = l10n.wordsRequired);
    if (!validName || noTimes || noDays || noWords) return;
    setState(() => _saving = true);
    final item = NewItem(
      displayName: _name.text,
      strengthText: _strength.text,
      times: asNeeded ? const [] : List.of(_times),
      repeat: _repeat,
      priority: _priority,
      directionsText: _draft?.directions,
      din: _draft?.din,
      lockedPattern: _locked,
      kind: _kind,
      tokens: _vitamin ? List.of(_tapped) : const [],
      aliases: [
        for (final n in {
          ...?_din?.names,
          // How the phone read a marked name, if the person corrected it.
          if (_markedRead case final read? when read.length <= 120) read,
        })
          if (n.toLowerCase() != _name.text.trim().toLowerCase()) n,
      ],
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
/// "How often: set by the label — Twice a day", with what can still change.
class _LockedCard extends StatelessWidget {
  const _LockedCard({
    required this.howOften,
    required this.explain,
    this.onUnlock,
  });
  final String howOften;
  final String explain;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('lockedSchedule'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.lockedTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              howOften,
              key: const Key('lockedHowOften'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(explain, style: theme.textTheme.bodyLarge),
            if (onUnlock != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('unlockSchedule'),
                  onPressed: onUnlock,
                  child: Text(l10n.unlockSchedule),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The words read from a vitamin bottle, as chips to tap (spec 9.2).
class _WordsCard extends StatelessWidget {
  const _WordsCard({
    required this.words,
    required this.tapped,
    required this.onTap,
    this.error,
  });
  final List<String> words;
  final List<String> tapped;
  final ValueChanged<String> onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('bottleWords'),
      margin: const EdgeInsets.only(top: 8),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.wordsTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(l10n.wordsHint, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, word) in words.indexed)
                  FilterChip(
                    key: Key('word-$i'),
                    label: Text(word),
                    selected: tapped.contains(word),
                    onSelected: (_) => onTap(word),
                  ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error!,
                  key: const Key('wordsError'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.din,
    required this.dinLooking,
    required this.strength,
    required this.name,
  });

  /// The name as it stands in the form.
  final String name;

  /// What the label didn't give and the form still lacks.
  String? _missing(AppLocalizations l10n) {
    if (draft.name == null && name.trim().isEmpty) return l10n.scanMissingName;
    if (draft.strength == null && strength.trim().isEmpty) {
      return l10n.scanMissingStrength;
    }
    return null;
  }

  final LabelDraft draft;
  final DinProduct? din;
  final bool dinLooking;

  /// The strength as it stands in the form, to compare with the DIN's.
  final String strength;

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
                  if (_missing(l10n) case final missing?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        missing,
                        key: const Key('scanMissing'),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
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
                  if (dinLooking)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.dinLooking,
                        key: const Key('dinLooking'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  if (din case final din?) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.dinFound(_describe(din)),
                      key: const Key('dinFound'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (din.mismatches(strength))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          l10n.dinMismatch(
                            strength.trim(),
                            din.strengthKeys.join(', '),
                          ),
                          key: const Key('dinMismatch'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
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

/// "Fictionol: fictionolol 2.5 mg" from a DIN lookup.
String _describe(DinProduct p) {
  final parts = [
    for (final i in p.ingredients)
      [
        i.name.toLowerCase(),
        if (i.strengthKey.isNotEmpty) i.strengthKey,
      ].join(' '),
  ];
  final brand = p.names.isEmpty ? p.din : p.names.first;
  return parts.isEmpty ? brand : '$brand: ${parts.join(', ')}';
}
