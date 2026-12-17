import 'package:domain/domain.dart' show PlannedReminder;

import '../l10n/generated/app_localizations.dart';
import 'reminder_service.dart';

/// Reminder wording. Follow-ups say "not recorded yet" and never suggest
/// taking another dose (spec 7.2).
ReminderText Function(PlannedReminder) reminderText(AppLocalizations l10n) =>
    (r) => (
      title: r.ring ? l10n.reminderTitle : l10n.reminderFollowUpTitle,
      body: r.itemNames.join(', '),
      snooze: l10n.reminderSnooze,
      unsure: l10n.reminderUnsure,
      check: l10n.reminderCheck,
    );

ReminderLabels reminderLabels(AppLocalizations l10n) => (
  snooze: l10n.reminderSnooze,
  unsure: l10n.reminderUnsure,
  check: l10n.reminderCheck,
);
