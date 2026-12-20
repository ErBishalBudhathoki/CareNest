import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const String kDefaultAustralianTimeZone = 'Australia/Sydney';

/// Australian state/territory → IANA time zone. Schedule times follow the
/// organisation's registered state (NSW → Sydney, ACT → Canberra, etc.).
const Map<String, String> _stateTimeZones = {
  'NSW': 'Australia/Sydney',
  'NEW SOUTH WALES': 'Australia/Sydney',
  'SYDNEY': 'Australia/Sydney',
  'VIC': 'Australia/Melbourne',
  'VICTORIA': 'Australia/Melbourne',
  'MELBOURNE': 'Australia/Melbourne',
  'QLD': 'Australia/Brisbane',
  'QUEENSLAND': 'Australia/Brisbane',
  'BRISBANE': 'Australia/Brisbane',
  'SA': 'Australia/Adelaide',
  'SOUTH AUSTRALIA': 'Australia/Adelaide',
  'ADELAIDE': 'Australia/Adelaide',
  'WA': 'Australia/Perth',
  'WESTERN AUSTRALIA': 'Australia/Perth',
  'PERTH': 'Australia/Perth',
  'TAS': 'Australia/Hobart',
  'TASMANIA': 'Australia/Hobart',
  'HOBART': 'Australia/Hobart',
  'NT': 'Australia/Darwin',
  'NORTHERN TERRITORY': 'Australia/Darwin',
  'DARWIN': 'Australia/Darwin',
  'ACT': 'Australia/Canberra',
  'AUSTRALIAN CAPITAL TERRITORY': 'Australia/Canberra',
  'CANBERRA': 'Australia/Canberra',
};

String timeZoneForAustralianState(String? state) {
  final key = (state ?? '')
      .trim()
      .toUpperCase()
      .replaceAll(RegExp(r'[.\-_]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (key.isEmpty) return kDefaultAustralianTimeZone;
  final direct = _stateTimeZones[key];
  if (direct != null) return direct;
  final compact = key.replaceAll(' ', '');
  final compactMatch = _stateTimeZones[compact];
  if (compactMatch != null) return compactMatch;
  for (final token in key.split(' ')) {
    final match = _stateTimeZones[token];
    if (match != null) return match;
  }
  return kDefaultAustralianTimeZone;
}

bool _tzInitialized = false;
void _ensureTimeZonesInitialized() {
  if (_tzInitialized) return;
  tzdata.initializeTimeZones();
  _tzInitialized = true;
}

/// Converts an absolute instant (usually UTC from the API) to a DateTime whose
/// fields are the wall clock in [timeZoneName]. Safe to pass to DateFormat.
DateTime toOrgTime(DateTime instant, String timeZoneName) {
  _ensureTimeZonesInitialized();
  try {
    final location = tz.getLocation(timeZoneName);
    return tz.TZDateTime.from(instant.toUtc(), location);
  } catch (_) {
    return instant.toLocal();
  }
}

/// Interprets a wall-clock date/time as the organisation's state time and
/// returns the UTC instant (for sending to the API).
DateTime orgWallClockToUtc(DateTime wallClock, String timeZoneName) {
  _ensureTimeZonesInitialized();
  try {
    final location = tz.getLocation(timeZoneName);
    return tz.TZDateTime(
      location,
      wallClock.year,
      wallClock.month,
      wallClock.day,
      wallClock.hour,
      wallClock.minute,
    ).toUtc();
  } catch (_) {
    return wallClock.toUtc();
  }
}

/// IANA time zone for the organisation's registered state.
final orgTimeZoneProvider = FutureProvider.family<String, String>((
  ref,
  organizationId,
) async {
  if (organizationId.isEmpty) return kDefaultAustralianTimeZone;

  final cached = ref.read(organizationProvider).currentOrganization;
  if (cached != null && cached.id == organizationId) {
    final state = cached.address?.state;
    if (state != null && state.trim().isNotEmpty) {
      return timeZoneForAustralianState(state);
    }
  }

  try {
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getOrganizationDetails(organizationId);
    final org = response['organization'] ?? response['data'];
    if (org is Map) {
      final address = org['address'];
      if (address is Map && address['state'] != null) {
        return timeZoneForAustralianState(address['state'].toString());
      }
      if (org['state'] != null) {
        return timeZoneForAustralianState(org['state'].toString());
      }
    }
  } catch (_) {
    // Fall through to the default zone.
  }
  return kDefaultAustralianTimeZone;
});
