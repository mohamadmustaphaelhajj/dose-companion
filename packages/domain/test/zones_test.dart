import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('timeOf and dateOf give the local clock in the zone', () {
    // 02:30 UTC on Dec 17 is 21:30 on Dec 16 in Toronto (UTC-5).
    final instant = DateTime.utc(2026, 12, 17, 2, 30);
    expect(Zones.timeOf(instant, 'America/Toronto'), const LocalTime(21, 30));
    expect(Zones.dateOf(instant, 'America/Toronto').toString(), '2026-12-16');
    expect(Zones.timeOf(instant, 'UTC'), const LocalTime(2, 30));
  });

  test('timeOf follows daylight saving time', () {
    // July: Toronto is UTC-4.
    final summer = DateTime.utc(2026, 7, 1, 12);
    expect(Zones.timeOf(summer, 'America/Toronto'), const LocalTime(8, 0));
  });
}
