import 'package:carenest/app/shared/utils/org_time_zone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps Australian states and territories to IANA zones', () {
    expect(timeZoneForAustralianState('NSW'), 'Australia/Sydney');
    expect(timeZoneForAustralianState('N.S.W.'), 'Australia/Sydney');
    expect(timeZoneForAustralianState('New South Wales'), 'Australia/Sydney');
    expect(timeZoneForAustralianState('ACT'), 'Australia/Canberra');
    expect(timeZoneForAustralianState('A.C.T.'), 'Australia/Canberra');
    expect(timeZoneForAustralianState('Victoria'), 'Australia/Melbourne');
    expect(timeZoneForAustralianState('QLD'), 'Australia/Brisbane');
    expect(timeZoneForAustralianState('SA'), 'Australia/Adelaide');
    expect(timeZoneForAustralianState('WA'), 'Australia/Perth');
    expect(timeZoneForAustralianState('TAS'), 'Australia/Hobart');
    expect(timeZoneForAustralianState('NT'), 'Australia/Darwin');
    expect(timeZoneForAustralianState(''), 'Australia/Sydney');
    expect(timeZoneForAustralianState(null), 'Australia/Sydney');
  });

  test('converts UTC instants to the organisation state wall clock', () {
    // 2026-12-20T22:00Z is 09:00 AEDT on 21 Dec in NSW/ACT, but 06:00 in Perth.
    final instant = DateTime.utc(2026, 12, 20, 22, 0);
    final sydney = toOrgTime(instant, 'Australia/Sydney');
    expect([sydney.year, sydney.month, sydney.day, sydney.hour, sydney.minute], [2026, 12, 21, 9, 0]);
    final canberra = toOrgTime(instant, 'Australia/Canberra');
    expect([canberra.year, canberra.month, canberra.day, canberra.hour, canberra.minute], [2026, 12, 21, 9, 0]);
    final perth = toOrgTime(instant, 'Australia/Perth');
    expect([perth.year, perth.month, perth.day, perth.hour, perth.minute], [2026, 12, 21, 6, 0]);
    final brisbane = toOrgTime(instant, 'Australia/Brisbane');
    expect([brisbane.hour], [8]);
  });

  test('converts organisation wall clock to UTC including DST', () {
    expect(
      orgWallClockToUtc(DateTime(2026, 12, 21, 9, 0), 'Australia/Sydney').toIso8601String(),
      '2026-12-20T22:00:00.000Z',
    );
    expect(
      orgWallClockToUtc(DateTime(2026, 7, 1, 9, 0), 'Australia/Sydney').toIso8601String(),
      '2026-06-30T23:00:00.000Z',
    );
    expect(
      orgWallClockToUtc(DateTime(2026, 12, 21, 9, 0), 'Australia/Perth').toIso8601String(),
      '2026-12-21T01:00:00.000Z',
    );
    expect(
      orgWallClockToUtc(DateTime(2026, 12, 21, 9, 0), 'Australia/Adelaide').toIso8601String(),
      '2026-12-20T22:30:00.000Z',
    );
  });
}
