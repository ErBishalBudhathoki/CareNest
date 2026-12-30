import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/backend/pinned_http_client.dart';
import 'package:carenest/config/environment.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class ApiUsageDashboardView extends StatelessWidget {
  const ApiUsageDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _ApiUsageDashboardViewBody(),
    );
  }
}

class _ApiUsageDashboardViewBody extends ConsumerStatefulWidget {
  const _ApiUsageDashboardViewBody();

  @override
  ConsumerState<_ApiUsageDashboardViewBody> createState() =>
      _ApiUsageDashboardViewState();
}

class _ApiUsageDashboardViewState
    extends ConsumerState<_ApiUsageDashboardViewBody> {
  late final ApiMethod _api;
  Map<String, dynamic>? _analyticsData;
  Map<String, dynamic>? _realTimeData;
  Map<String, dynamic>? _rateLimitConfig;
  List<dynamic> _blockedIPs = [];
  List<dynamic> _failedAttempts = [];
  List<dynamic> _activeConnections = [];
  String? _error;
  bool _loading = true;
  bool _realTimeLoading = false;

  // Live SSE
  final List<Map<String, dynamic>> _liveEvents = [];
  StreamSubscription<String>? _sseSub;
  http.Client? _sseClient;

  // Organization ID for API calls
  String? _organizationId;

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
    _getOrganizationId().then((_) async {
      // Establish SSE first so analytics can include this connection
      _connectSSE();
      // Give the server a brief moment to register this SSE client
      await Future.delayed(const Duration(milliseconds: 300));
      _loadAll();
    });
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _sseClient?.close();
    super.dispose();
  }

  Future<void> _getOrganizationId() async {
    final sharedUtils = SharedPreferencesUtils();
    await sharedUtils.init();
    _organizationId = sharedUtils.getString('organizationId');
  }

  Map<String, String> _organizationHeaders() {
    final orgId = _organizationId;
    if (orgId == null || orgId.isEmpty) return const {};
    return {'x-organization-id': orgId};
  }

  Future<void> _loadAll() async {
    if (_organizationId == null) {
      setState(() {
        _error = AppLocalizations.of(context)!.organizationIdNotAvailable;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final futures = [
        _api.get(
          'analytics/api-usage/$_organizationId',
          headers: _organizationHeaders(),
        ),
        _api.get(
          'analytics/api-usage/rate-limits',
          headers: _organizationHeaders(),
        ),
        _api.get(
          'analytics/api-usage/realtime/$_organizationId',
          headers: _organizationHeaders(),
        ),
      ];

      // Try to fetch admin rate limit status (optional: requires admin privileges)
      // If unauthorized, we just ignore the result and rely on analytics payload.
      futures.add(
        _api
            .get('security/rate-limit/status', headers: _organizationHeaders())
            .catchError((_) => <String, dynamic>{'success': false}),
      );

      final results = await Future.wait(futures);

      if (!mounted) return;
      // Check for errors among the first three critical calls
      String? firstError;
      for (int i = 0; i < 3; i++) {
        final r = results[i];
        if (r['success'] == false) {
          firstError =
              (r['message'] ??
                      r['error'] ??
                      AppLocalizations.of(context)!.requestFailed)
                  .toString();
          break;
        }
      }

      if (firstError != null) {
        setState(() {
          _error = firstError;
          _analyticsData = null;
          _rateLimitConfig = null;
          _realTimeData = null;
          _loading = false;
        });
        return;
      }

      setState(() {
        final analyticsResult = results[0];
        final rateLimitResult = results[1];
        final realTimeResult = results[2];
        final statusResult = results.length > 3 ? results[3] : null;

        _analyticsData = analyticsResult['data'] ?? {};
        _rateLimitConfig = rateLimitResult['data'] ?? {};
        _realTimeData = realTimeResult['data'] ?? {};

        // Extract security data from analytics by default
        _blockedIPs = _analyticsData?['security']?['blockedIPs'] ?? [];
        _failedAttempts = _analyticsData?['security']?['failedAttempts'] ?? [];

        // If admin status endpoint succeeded, prefer its data
        if (statusResult != null) {
          final Map<String, dynamic> statusMap = statusResult;
          if (statusMap['success'] == true) {
            final statusData = statusMap['data'] as Map<String, dynamic>?;
            if (statusData != null) {
              _blockedIPs = (statusData['blockedIPs'] as List?) ?? _blockedIPs;
              _failedAttempts =
                  (statusData['failedAttempts'] as List?) ?? _failedAttempts;
            }
          }
        }

        // Also update active connections from analytics/realtime
        _activeConnections =
            _analyticsData?['security']?['activeConnections'] ?? [];

        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = AppLocalizations.of(
          context,
        )!.failedToLoadApiUsage(e.toString());
        _loading = false;
      });
    }
  }

  void _connectSSE() async {
    if (_organizationId == null) {
      debugPrint(
        '[SSE] Organization ID not available, skipping SSE connection',
      );
      return;
    }

    try {
      // Fresh (non-shared) pinned client: this view closes it on dispose
      // to cancel the stream, so it must not be the shared instance.
      _sseClient = PinnedHttpClient.clientForBackendUrl(
        AppConfig.baseUrl,
        Uri.parse(AppConfig.baseUrl),
        shared: false,
      );
      final resp = await _api.openSseStream(
        'analytics/api-usage/stream/$_organizationId',
        client: _sseClient!,
        headers: {
          'Accept': 'text/event-stream',
          'Cache-Control': 'no-cache',
          ..._organizationHeaders(),
        },
      );
      debugPrint('[SSE] Response status: ${resp.statusCode}');
      if (resp.statusCode != 200) {
        if (mounted) {
          _showErrorSnackbar(
            AppLocalizations.of(
              context,
            )!.liveStreamUnavailable('${resp.statusCode}'),
          );
        }
        return;
      }

      // Transform to lines and parse SSE events
      final stream = resp.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      String buffer = '';
      _sseSub = stream.listen(
        (line) {
          if (line.isEmpty) {
            // end of event
            if (buffer.isNotEmpty) {
              try {
                final dataIndex = buffer.indexOf('data:');
                if (dataIndex != -1) {
                  final payload = buffer.substring(dataIndex + 5).trim();
                  final jsonStart = payload.indexOf('{');
                  final jsonStr = jsonStart == -1
                      ? payload
                      : payload.substring(jsonStart);
                  final decoded = json.decode(jsonStr);
                  // Only record actual request events; ignore ping/ready and other misc events
                  if (decoded is Map<String, dynamic> &&
                      decoded['type'] == 'request') {
                    setState(() {
                      _liveEvents.insert(0, decoded);
                      if (_liveEvents.length > 100) {
                        _liveEvents.removeLast();
                      }
                    });
                  }
                }
              } catch (e) {
                debugPrint('[SSE] Parse error: $e');
              }
              buffer = '';
            }
          } else if (line.startsWith('data:')) {
            buffer += (buffer.isEmpty ? '' : '\n') + line;
          }
        },
        onError: (err) {
          debugPrint('[SSE] Stream error: $err');
        },
        onDone: () {
          debugPrint('[SSE] Stream closed by server');
          // Retry after 5 seconds if still mounted
          if (mounted) {
            Future.delayed(const Duration(seconds: 5), () {
              if (mounted) _connectSSE();
            });
          }
        },
      );
    } catch (e) {
      debugPrint('[SSE] Exception: $e');
      // Retry after 5 seconds if still mounted
      if (mounted) {
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) _connectSSE();
        });
      }
    }
  }

  Future<void> _unblockIpAddress(String ipAddress) async {
    try {
      final res = await _api.post(
        'analytics/api-usage/unblock-ip',
        headers: _organizationHeaders(),
        body: {
          'ipAddress': ipAddress,
          if (_organizationId != null) 'organizationId': _organizationId,
        },
      );

      if (!mounted) return;

      if (res['success'] == true) {
        _showSuccessSnackbar(
          AppLocalizations.of(context)!.ipUnblockedSuccess(ipAddress),
        );
        _loadAll();
      } else {
        _showErrorSnackbar(
          AppLocalizations.of(context)!.failedToUnblockIp(
            res['message'] ?? AppLocalizations.of(context)!.unknown,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackbar(
        AppLocalizations.of(context)!.errorUnblockingIp(e.toString()),
      );
    }
  }

  Future<void> _resetRateLimitForIp(String ip) async {
    try {
      final res = await _api.post(
        'security/rate-limit/reset',
        headers: _organizationHeaders(),
        body: {
          'ip': ip,
          if (_organizationId != null) 'organizationId': _organizationId,
        },
      );

      if (!mounted) return;

      if (res['success'] == true) {
        _showSuccessSnackbar(
          AppLocalizations.of(context)!.rateLimitResetFor(ip),
        );
        _loadAll();
      } else {
        _showErrorSnackbar(
          AppLocalizations.of(context)!.failedToResetRateLimit(
            (res['message'] ?? AppLocalizations.of(context)!.unknown),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackbar(
        AppLocalizations.of(context)!.errorResettingRateLimit(e.toString()),
      );
    }
  }

  Future<void> _refreshRealTimeData() async {
    if (_organizationId == null) return;

    setState(() {
      _realTimeLoading = true;
    });

    try {
      final result = await _api.get(
        'analytics/api-usage/realtime/$_organizationId',
        headers: _organizationHeaders(),
      );

      if (result['success'] == true) {
        setState(() {
          _realTimeData = result['data'] ?? {};
          final ac = _realTimeData?['activeConnections'];
          if (ac is List) {
            _activeConnections = ac;
          }
          _realTimeLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _realTimeLoading = false;
      });
    }
  }

  void _showSuccessSnackbar(String message) {
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: t.card,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.lime, width: 1.5),
        ),
        content: Row(
          children: [
            Container(width: 6, height: 6, color: t.lime),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: t.mono(size: 11, weight: FontWeight.w700, color: t.text),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: t.card,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.error, width: 1.5),
        ),
        content: Row(
          children: [
            Container(width: 6, height: 6, color: t.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: t.mono(size: 11, weight: FontWeight.w700, color: t.text),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _resolveDisplayName(dynamic raw, {String fallback = 'Team member'}) {
    if (raw is Map) {
      final first = (raw['firstName'] ?? raw['userFirstName'] ?? '')
          .toString()
          .trim();
      final last = (raw['lastName'] ?? raw['userLastName'] ?? '')
          .toString()
          .trim();
      final combined = [first, last].where((s) => s.isNotEmpty).join(' ');
      if (combined.isNotEmpty) return combined;
      for (final key in const ['userName', 'displayName', 'name', 'fullName']) {
        final v = (raw[key] ?? '').toString().trim();
        if (v.isNotEmpty && !v.contains('@')) return v;
      }
    }
    return fallback;
  }

  int _asInt(dynamic v, {int fallback = 0}) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  String _inferMethod(String endpoint) {
    final trimmed = endpoint.trim().toUpperCase();
    for (final verb in const ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']) {
      if (trimmed.startsWith('$verb ')) return verb;
    }
    return 'API';
  }

  String _stripMethod(String endpoint) {
    final trimmed = endpoint.trim();
    for (final verb in const ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']) {
      if (trimmed.toUpperCase().startsWith('$verb ')) {
        return trimmed.substring(verb.length + 1);
      }
    }
    return trimmed;
  }

  Color _methodColor(TerminalThemeContext t, String method) {
    switch (method.toUpperCase()) {
      case 'POST':
      case 'PUT':
      case 'PATCH':
        return t.lime;
      case 'DELETE':
        return t.error;
      case 'GET':
      default:
        return t.cobalt;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.apiSecurity,
        subtitle: 'NDIS // API',
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: l10n.realTimeTooltip,
            onPressed: _realTimeLoading ? null : _refreshRealTimeData,
            icon: _realTimeLoading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: t.onPrimary,
                    ),
                  )
                : Icon(Icons.refresh, color: t.onPrimary, size: 20),
          ),
          IconButton(
            tooltip: l10n.reloadAllTooltip,
            onPressed: _loadAll,
            icon: Icon(Icons.download, color: t.onPrimary, size: 20),
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: TerminalPanel(
                stripeColor: t.lime,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LOADING TELEMETRY...',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TerminalNoticeBanner(
                      label: 'ERROR',
                      message: _error!,
                      isError: true,
                    ),
                    const SizedBox(height: 14),
                    TerminalActionButton(
                      label: l10n.retry,
                      icon: Icons.refresh,
                      onPressed: _loadAll,
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAll,
              color: t.lime,
              backgroundColor: t.panel,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  _buildOverviewKpis(t, l10n),
                  const SizedBox(height: 14),
                  _buildTrafficChartPanel(t, l10n),
                  const SizedBox(height: 16),
                  _buildEndpointLedger(t, l10n),
                  const SizedBox(height: 16),
                  _buildSecuritySection(t, l10n),
                  const SizedBox(height: 16),
                  _buildTopUsersSection(t, l10n),
                  const SizedBox(height: 16),
                  _buildRateLimitSection(t, l10n),
                  const SizedBox(height: 16),
                  _buildActiveConnections(t, l10n),
                  const SizedBox(height: 16),
                  _buildLiveEvents(t, l10n),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewKpis(TerminalThemeContext t, AppLocalizations l10n) {
    final metrics = _analyticsData?['metrics'] ?? {};
    final totalCalls = metrics['totalCalls'] ?? 0;
    final successRateVal = metrics['successRate'];
    final successRate = successRateVal is num
        ? successRateVal.toStringAsFixed(1)
        : '0.0';
    final avgRespVal = metrics['responseTime']?['average'];
    final avgResponseTime = avgRespVal is num
        ? avgRespVal.toStringAsFixed(1)
        : '0.0';
    final activeUsers = _activeConnections.length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: l10n.totalApiCalls,
                value: '$totalCalls',
                detail: 'TOTAL VOLUME',
                accent: t.lime,
                icon: Icons.api,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.successRate,
                value: '$successRate%',
                detail: (successRateVal is num && successRateVal < 95)
                    ? 'DEGRADED'
                    : 'NOMINAL',
                accent: (successRateVal is num && successRateVal < 95)
                    ? t.orange
                    : t.cobalt,
                valueColor: (successRateVal is num && successRateVal < 95)
                    ? t.orange
                    : t.text,
                icon: Icons.check_circle_outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: l10n.avgResponseTime,
                value: '${avgResponseTime}ms',
                detail: 'MEAN LATENCY',
                accent: t.orange,
                icon: Icons.speed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.activeUsers,
                value: '$activeUsers',
                detail: 'LIVE SESSIONS',
                accent: t.lime,
                icon: Icons.people_outline,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTrafficChartPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final metrics = _analyticsData?['metrics'] ?? {};
    final endpointStats = metrics['endpointStats'] is Map
        ? metrics['endpointStats'] as Map
        : const {};
    final bars = endpointStats.entries.take(12).toList();
    final maxCount = bars.fold<int>(
      1,
      (best, entry) =>
          math.max(best, _asInt(entry.value is Map ? entry.value['count'] : 0)),
    );

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'REQUEST VOLUME',
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: _liveEvents.isNotEmpty
                    ? 'LIVE // ${_liveEvents.length}'
                    : 'LIVE // 24H',
                color: t.lime,
                showLed: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (bars.isEmpty)
            Container(
              height: 92,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Text(
                'NO TRAFFIC SAMPLES',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 104,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final raw = bars[i].value;
                          final count = _asInt(raw is Map ? raw['count'] : 0);
                          final sr = raw is Map
                              ? (raw['successRate'] is num
                                    ? (raw['successRate'] as num).toDouble()
                                    : 100.0)
                              : 100.0;
                          final factor = (count / maxCount).clamp(0.08, 1.0);
                          final barColor = sr < 90
                              ? t.orange
                              : (i.isEven ? t.lime : t.cobalt);
                          return FractionallySizedBox(
                            heightFactor: factor,
                            alignment: Alignment.bottomCenter,
                            child: Container(color: barColor),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${bars.length} ENDPOINTS',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  'PEAK $maxCount CALLS',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.lime,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEndpointLedger(TerminalThemeContext t, AppLocalizations l10n) {
    final metrics = _analyticsData?['metrics'] ?? {};
    final endpointStats = metrics['endpointStats'] is Map
        ? metrics['endpointStats'] as Map
        : const {};
    final entries = endpointStats.entries.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.topEndpoints,
          trailing: '${entries.length.toString().padLeft(2, '0')} ACTIVE',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          TerminalPanel(
            padding: const EdgeInsets.all(14),
            child: Text(
              'NO ENDPOINT ACTIVITY',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w600,
                color: t.muted,
              ),
            ),
          )
        else
          ...entries.map((entry) {
            final endpoint = entry.key.toString();
            final stats = entry.value is Map ? entry.value as Map : const {};
            final successRate = stats['successRate'] is num
                ? (stats['successRate'] as num).toDouble()
                : 0.0;
            final avgMs = stats['avgTime'] is num
                ? (stats['avgTime'] as num).toStringAsFixed(0)
                : '0';
            final method = _inferMethod(endpoint);
            final path = _stripMethod(endpoint);
            final healthy = successRate > 90;
            final ledColor = healthy ? t.lime : t.orange;
            final methodBg = _methodColor(t, method);

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: methodBg,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Text(
                      method,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: terminalInkOn(methodBg),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.calls('${stats['count'] ?? 0}', avgMs),
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w500,
                            color: t.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${avgMs}ms',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: healthy ? t.muted : t.orange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(width: 7, height: 7, color: ledColor),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSecuritySection(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.securityStatus,
          trailing: _blockedIPs.isNotEmpty ? 'ALERT' : 'CLEAR',
          accent: _blockedIPs.isNotEmpty ? t.error : t.lime,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          padding: EdgeInsets.zero,
          borderWidth: 1.5,
          child: Column(
            children: [
              _buildMetricRow(
                t: t,
                icon: Icons.block,
                iconColor: t.error,
                title: l10n.blockedIpAddresses,
                subtitle: l10n.ipsCurrentlyBlocked('${_blockedIPs.length}'),
                trailing: TerminalStatusChip(
                  label: '${_blockedIPs.length}',
                  color: t.error,
                  fontSize: 10,
                ),
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildMetricRow(
                t: t,
                icon: Icons.warning_amber_rounded,
                iconColor: t.orange,
                title: l10n.failedAttempts,
                subtitle: l10n.recentFailedAttempts(
                  '${_failedAttempts.length}',
                ),
                trailing: TerminalStatusChip(
                  label: '${_failedAttempts.length}',
                  color: t.orange,
                  fontSize: 10,
                ),
              ),
              if (_blockedIPs.isNotEmpty)
                ..._blockedIPs.take(3).map((ip) {
                  final ipStr = (ip['ip'] ?? l10n.unknown).toString();
                  final expiresRaw = ip['expiresAt']?.toString() ?? '';
                  final expiresDate =
                      expiresRaw.split('T').isNotEmpty && expiresRaw.isNotEmpty
                      ? expiresRaw.split('T')[0]
                      : l10n.unknown;
                  return Column(
                    children: [
                      Divider(color: t.line, height: 1, thickness: 1),
                      _buildMetricRow(
                        t: t,
                        icon: Icons.computer,
                        iconColor: t.muted,
                        title: ipStr,
                        subtitle: l10n.expiresDetailLabel(expiresDate),
                        trailing: IconButton(
                          icon: Icon(Icons.lock_open, size: 17, color: t.lime),
                          onPressed: () => _unblockIpAddress(ipStr),
                          tooltip: l10n.unblockThisIp,
                        ),
                      ),
                    ],
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopUsersSection(TerminalThemeContext t, AppLocalizations l10n) {
    final userPatterns = _analyticsData?['userPatterns'] is List
        ? _analyticsData!['userPatterns'] as List
        : const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.topUsers,
          trailing: '${userPatterns.length} TRACKED',
          accent: t.cobalt,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          padding: EdgeInsets.zero,
          child: userPatterns.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'NO USER ACTIVITY',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < math.min(5, userPatterns.length); i++)
                      () {
                        final user = userPatterns[i];
                        final displayName = _resolveDisplayName(user);
                        final lastRaw = user is Map
                            ? (user['lastActivity']?.toString() ?? '')
                            : '';
                        final lastDate = lastRaw.isNotEmpty
                            ? lastRaw.split('T').first
                            : l10n.unknown;
                        final level = user is Map
                            ? (user['activityLevel'] ?? 'low').toString()
                            : 'low';
                        final totalCalls = user is Map
                            ? (user['totalCalls'] ?? 0)
                            : 0;
                        final levelColor = level == 'high' ? t.lime : t.muted;

                        return Column(
                          children: [
                            if (i > 0)
                              Divider(color: t.line, height: 1, thickness: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  TerminalMonogramTile(
                                    name: displayName,
                                    accent: levelColor,
                                    size: 36,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.display(
                                            size: 13.5,
                                            weight: FontWeight.w700,
                                            color: t.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          l10n.callsAndLast(
                                            '$totalCalls',
                                            lastDate,
                                          ),
                                          style: t.mono(
                                            size: 9.5,
                                            weight: FontWeight.w500,
                                            color: t.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TerminalStatusChip(
                                    label: level,
                                    color: levelColor,
                                    fontSize: 9,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildRateLimitSection(TerminalThemeContext t, AppLocalizations l10n) {
    final data = _rateLimitConfig;
    final configEntries = data == null
        ? const <MapEntry<String, dynamic>>[]
        : data.entries
              .where((entry) => entry.key != 'default')
              .take(6)
              .toList();

    final Map<String, Map<String, dynamic>> rateLimitedByIp = {};
    for (final fa in _failedAttempts) {
      final ip = fa is Map ? (fa['ip']?.toString() ?? '') : '';
      if (ip.isEmpty) continue;
      rateLimitedByIp[ip] = {
        'ip': ip,
        'attempts': _asInt(fa['attempts']),
        'lastAttemptAt': (fa['lastAttemptAt'] ?? '').toString(),
        'blockedUntil': null,
      };
    }
    for (final b in _blockedIPs) {
      final ip = b is Map ? (b['ip']?.toString() ?? '') : '';
      if (ip.isEmpty) continue;
      final existing =
          rateLimitedByIp[ip] ?? {'ip': ip, 'attempts': 0, 'lastAttemptAt': ''};
      existing['blockedUntil'] = (b['expiresAt'] ?? '').toString();
      rateLimitedByIp[ip] = existing;
    }
    final entries = rateLimitedByIp.values.toList()
      ..sort((a, b) {
        final aBlocked = (a['blockedUntil'] ?? '').toString().isNotEmpty;
        final bBlocked = (b['blockedUntil'] ?? '').toString().isNotEmpty;
        if (aBlocked != bBlocked) return bBlocked ? 1 : -1;
        return _asInt(b['attempts']) - _asInt(a['attempts']);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.rateLimit,
          trailing: l10n.entries('${entries.length}'),
          accent: t.orange,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (configEntries.isEmpty)
                _buildMetricRow(
                  t: t,
                  icon: Icons.info_outline,
                  iconColor: t.muted,
                  title: l10n.noRateLimitConfig,
                )
              else
                for (var i = 0; i < configEntries.length; i++) ...[
                  if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
                  () {
                    final entry = configEntries[i];
                    final cfg = entry.value;
                    final maxVal = _asInt(cfg is Map ? cfg['max'] : null);
                    final windowMsVal = _asInt(
                      cfg is Map ? cfg['windowMs'] : null,
                      fallback: 60000,
                    );
                    final chipColor = maxVal <= 5
                        ? t.error
                        : maxVal <= 10
                        ? t.orange
                        : t.lime;
                    return _buildMetricRow(
                      t: t,
                      icon: Icons.lock_clock,
                      iconColor: chipColor,
                      title: entry.key.toString(),
                      subtitle: l10n.requestsPerMinutes(
                        '$maxVal',
                        '${windowMsVal ~/ 60000}',
                      ),
                      trailing: TerminalStatusChip(
                        label: '$maxVal',
                        color: chipColor,
                        fontSize: 10,
                      ),
                    );
                  }(),
                ],
              Divider(color: t.line, height: 1, thickness: 1.5),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(Icons.security, size: 17, color: t.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.rateLimitedUsers,
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                          Text(
                            l10n.entries('${entries.length}'),
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TerminalActionButton(
                      label: l10n.resetAll,
                      icon: Icons.refresh,
                      outlined: true,
                      expand: false,
                      height: 32,
                      borderColor: entries.isEmpty ? t.line : t.lime,
                      foreground: entries.isEmpty ? t.muted : t.lime,
                      onPressed: entries.isEmpty
                          ? null
                          : () async {
                              try {
                                final res = await _api.post(
                                  'security/rate-limit/reset',
                                  headers: _organizationHeaders(),
                                  body: {
                                    'resetAll': true,
                                    if (_organizationId != null)
                                      'organizationId': _organizationId,
                                  },
                                );
                                if (!mounted) return;
                                if (res['success'] == true) {
                                  _showSuccessSnackbar(l10n.allRateLimitsReset);
                                  _loadAll();
                                } else {
                                  _showErrorSnackbar(
                                    l10n.failedToResetAll(
                                      (res['message'] ?? l10n.unknown),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!mounted) return;
                                _showErrorSnackbar(
                                  l10n.errorResettingAll(e.toString()),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
              Divider(color: t.line, height: 1, thickness: 1),
              if (entries.isEmpty)
                _buildMetricRow(
                  t: t,
                  icon: Icons.verified_user_outlined,
                  iconColor: t.lime,
                  title: l10n.noRateLimitedUsers,
                )
              else
                for (var i = 0; i < math.min(10, entries.length); i++) ...[
                  if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
                  () {
                    final e = entries[i];
                    final ip = (e['ip'] ?? l10n.unknown).toString();
                    final attempts = _asInt(e['attempts']);
                    final lastAttemptAt = (e['lastAttemptAt'] ?? '').toString();
                    final blockedUntil = (e['blockedUntil'] ?? '').toString();
                    final isBlocked = blockedUntil.isNotEmpty;
                    final subtitleParts = <String>[
                      l10n.attempts('$attempts'),
                      if (lastAttemptAt.isNotEmpty)
                        l10n.last(lastAttemptAt.split('T').first),
                      if (isBlocked)
                        l10n.blockedUntil(
                          blockedUntil.split('T').length > 1 &&
                                  blockedUntil.split('T')[1].length >= 5
                              ? '${blockedUntil.split('T')[0]} ${blockedUntil.split('T')[1].substring(0, 5)}'
                              : blockedUntil,
                        ),
                    ];
                    return _buildMetricRow(
                      t: t,
                      icon: isBlocked ? Icons.lock : Icons.error_outline,
                      iconColor: isBlocked ? t.error : t.orange,
                      title: ip,
                      subtitle: subtitleParts.join(' • '),
                      trailing: TerminalActionButton(
                        label: l10n.reset,
                        outlined: true,
                        expand: false,
                        height: 30,
                        borderColor: t.lime,
                        foreground: t.lime,
                        onPressed: () => _resetRateLimitForIp(ip),
                      ),
                    );
                  }(),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveConnections(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.activeConnections,
          trailing: '${_activeConnections.length} LIVE',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          padding: EdgeInsets.zero,
          child: _activeConnections.isEmpty
              ? _buildMetricRow(
                  t: t,
                  icon: Icons.wifi_off,
                  iconColor: t.muted,
                  title: l10n.noActiveConnections,
                )
              : Column(
                  children: [
                    for (
                      var i = 0;
                      i < math.min(5, _activeConnections.length);
                      i++
                    ) ...[
                      if (i > 0)
                        Divider(color: t.line, height: 1, thickness: 1),
                      () {
                        final connection = _activeConnections[i];
                        final ipFallback =
                            (connection is Map ? (connection['ip'] ?? '') : '')
                                .toString()
                                .trim();
                        final label = _resolveDisplayName(
                          connection,
                          fallback: ipFallback.isNotEmpty
                              ? ipFallback
                              : 'Active session',
                        );
                        final connectedRaw = connection is Map
                            ? (connection['connectedAt']?.toString() ?? '')
                            : '';
                        final timePart =
                            connectedRaw.split('T').length > 1 &&
                                connectedRaw.split('T')[1].length >= 5
                            ? connectedRaw.split('T')[1].substring(0, 5)
                            : l10n.unknown;
                        return _buildMetricRow(
                          t: t,
                          icon: Icons.wifi,
                          iconColor: t.lime,
                          title: label,
                          subtitle: l10n.connected(timePart),
                          trailing: TerminalStatusChip(
                            label:
                                '${connection is Map ? (connection['requests'] ?? 0) : 0}',
                            color: t.lime,
                            fontSize: 10,
                          ),
                        );
                      }(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildLiveEvents(TerminalThemeContext t, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.liveSse,
          trailing: _liveEvents.isNotEmpty ? 'STREAMING' : 'STANDBY',
          accent: _liveEvents.isNotEmpty ? t.lime : t.muted,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          padding: EdgeInsets.zero,
          child: _liveEvents.isEmpty
              ? _buildMetricRow(
                  t: t,
                  icon: Icons.bolt,
                  iconColor: t.muted,
                  title: 'Waiting for live request events…',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _liveEvents.length; i++) ...[
                      if (i > 0)
                        Divider(color: t.line, height: 1, thickness: 1),
                      () {
                        final ev = _liveEvents[i];
                        final method = (ev['method'] ?? 'API').toString();
                        final path = (ev['path'] ?? '').toString();
                        final statusStr = (ev['status'] ?? '').toString();
                        final statusInt = int.tryParse(statusStr) ?? 0;
                        final ip = (ev['ip'] ?? '').toString();
                        final userName = _resolveDisplayName(ev, fallback: '');
                        final userInfo = userName.isNotEmpty
                            ? ' • $userName'
                            : '';
                        final statusColor = statusInt >= 400
                            ? t.error
                            : statusInt >= 300
                            ? t.orange
                            : t.lime;
                        final methodBg = _methodColor(t, method);

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2.5,
                                ),
                                alignment: Alignment.center,
                                color: methodBg,
                                child: Text(
                                  method.toUpperCase(),
                                  style: t.mono(
                                    size: 8.5,
                                    weight: FontWeight.w800,
                                    color: terminalInkOn(methodBg),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      path,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.mono(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: t.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'IP: $ip$userInfo',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.mono(
                                        size: 9.5,
                                        weight: FontWeight.w500,
                                        color: t.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (statusStr.isNotEmpty)
                                TerminalStatusChip(
                                  label: statusStr,
                                  color: statusColor,
                                  fontSize: 9,
                                ),
                            ],
                          ),
                        );
                      }(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildMetricRow({
    required TerminalThemeContext t,
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }
}
