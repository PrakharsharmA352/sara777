import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

/// Admin Console screen for SattaAPI live market/result sync & 1-min cron config.
class SattaSyncScreen extends StatefulWidget {
  const SattaSyncScreen({super.key});

  @override
  State<SattaSyncScreen> createState() => _SattaSyncScreenState();
}

class _SattaSyncScreenState extends State<SattaSyncScreen> {
  final _endpointCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  final _domainKeyCtrl = TextEditingController();
  final _domainCtrl = TextEditingController();

  bool _loading = true;
  bool _syncing = false;
  bool _saving = false;
  bool _autoSync = true;

  Map<String, dynamic> _config = const {};
  int _totalMarkets = 0;
  int _activeMarkets = 0;
  String _cronCommand = '';
  List<Map<String, dynamic>> _markets = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _endpointCtrl.dispose();
    _apiKeyCtrl.dispose();
    _domainKeyCtrl.dispose();
    _domainCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait([
        AdminApi.instance.get('/admin/satta-sync/status'),
        AdminApi.instance.get('/admin/markets'),
      ]);

      final statusData = res[0];
      final marketsData = res[1];

      if (statusData is Map && mounted) {
        final cfg = Map<String, dynamic>.from((statusData['config'] as Map?) ?? {});
        _endpointCtrl.text = '${cfg['endpoint'] ?? ''}';
        _apiKeyCtrl.text = '${cfg['api_key'] ?? ''}';
        _domainKeyCtrl.text = '${cfg['domain_key'] ?? ''}';
        _domainCtrl.text = '${cfg['domain'] ?? ''}';
        setState(() {
          _config = cfg;
          _autoSync = cfg['auto_sync'] == true || cfg['auto_sync'] == 1;
          _totalMarkets = int.tryParse('${statusData['total_markets'] ?? 0}') ?? 0;
          _activeMarkets = int.tryParse('${statusData['active_markets'] ?? 0}') ?? 0;
          _cronCommand = '${statusData['cron_command'] ?? ''}';
        });
      }
      if (marketsData is List && mounted) {
        setState(() {
          _markets = marketsData.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveConfig() async {
    setState(() => _saving = true);
    try {
      await AdminApi.instance.put('/admin/satta-sync/config', {
        'endpoint': _endpointCtrl.text.trim(),
        'api_key': _apiKeyCtrl.text.trim(),
        'domain_key': _domainKeyCtrl.text.trim(),
        'domain': _domainCtrl.text.trim(),
        'auto_sync': _autoSync,
      });
      _toast('Live API configuration saved');
      await _load();
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _runSync() async {
    setState(() => _syncing = true);
    try {
      final data = await AdminApi.instance.post('/admin/satta-sync/run');
      final synced = data is Map ? (data['markets_synced'] ?? 0) : 0;
      final resultsUpd = data is Map ? (data['results_updated'] ?? 0) : 0;
      final bidsSettled = data is Map ? (data['bids_settled'] ?? 0) : 0;
      _toast('Synced $synced markets, $resultsUpd results updated, $bidsSettled bids settled');
      await _load();
    } catch (e) {
      _toast('$e');
      await _load();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _toggleMarketActive(Map<String, dynamic> market, bool active) async {
    try {
      await AdminApi.instance.post('/admin/markets', {
        'id': market['id'],
        'name': market['name'],
        'open_time': market['open_time'],
        'close_time': market['close_time'],
        'sort_order': market['sort_order'] ?? 0,
        'is_active': active,
      });
      await _load();
    } catch (e) {
      _toast('$e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final lastStatus = '${_config['last_sync_status'] ?? 'never'}';
    final statusOk = lastStatus == 'ok';
    final expiry = '${_config['expiry'] ?? ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'LIVE API SYNC (SATTAAPI.COM)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _syncing ? null : _runSync,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                  ),
                  icon: _syncing
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(_syncing ? 'Syncing...' : 'Sync Live Results Now'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(40),
            child: const Center(child: CircularProgressIndicator()),
          )
        else ...[
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _statCard(
                'Last Sync Status',
                statusOk ? 'SUCCESS' : lastStatus.toUpperCase(),
                '${_config['last_sync_at'] ?? 'Never synced'}',
                statusOk ? AppColors.success : AppColors.danger,
              ),
              _statCard(
                'API Expiry Date',
                expiry.isNotEmpty ? expiry : 'Sync to fetch',
                'Domain: ${_config['domain'] ?? 'sara777.work'}',
                AppColors.primary,
              ),
              _statCard(
                'Synced Markets',
                '$_activeMarkets / $_totalMarkets',
                'Active / Total in DB',
                AppColors.primary,
              ),
              _statCard(
                'Auto-Sync (1-Min Cron)',
                _autoSync ? 'ENABLED' : 'PAUSED',
                'Last: ${_config['last_results_updated'] ?? 0} results, ${_config['last_bids_settled'] ?? 0} bids',
                _autoSync ? AppColors.success : AppColors.textMuted,
              ),
            ],
          ),
          if ('${_config['last_sync_message'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: (statusOk ? AppColors.success : AppColors.danger).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (statusOk ? AppColors.success : AppColors.danger).withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'Last Sync Log: ${_config['last_sync_message']}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: statusOk ? AppColors.success : AppColors.danger,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Satta API Credentials & Cron Settings',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                TextField(
                  controller: _endpointCtrl,
                  decoration: const InputDecoration(labelText: 'API Endpoint URL', isDense: true),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _apiKeyCtrl,
                        decoration: const InputDecoration(labelText: 'API Key', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: _domainKeyCtrl,
                        decoration: const InputDecoration(labelText: 'Domain Key', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _domainCtrl,
                        decoration: const InputDecoration(labelText: 'Domain', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable Automatic 1-Minute Cron Sync', style: TextStyle(fontSize: 13.5)),
                  value: _autoSync,
                  onChanged: (v) => setState(() => _autoSync = v),
                ),
                if (_cronCommand.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: SelectableText(
                      'AWS Crontab (Every 1 min): $_cronCommand',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                ElevatedButton(
                  onPressed: _saving ? null : _saveConfig,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  child: Text(_saving ? 'Saving...' : 'Save API Config'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Market Timings & Betting Status (${_markets.length})',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 850),
                    child: Table(
                      border: TableBorder.all(color: AppColors.borderLight, width: 1),
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                          children: [
                            _th('#'),
                            _th('Market Name'),
                            _th('Open Time'),
                            _th('Close Time'),
                            _th('Result'),
                            _th('Betting Status'),
                            _th('Active'),
                          ],
                        ),
                        ..._markets.map((m) {
                          final active = m['is_active'] == 1 || m['is_active'] == true;
                          final isOpen = m['is_open_for_betting'] == true;
                          final label = '${m['status_label'] ?? (isOpen ? 'Market Running' : 'Market Close')}';
                          return TableRow(children: [
                            _td('${m['id']}'),
                            _td('${m['name']}'),
                            _td('${m['open_time']}'),
                            _td('${m['close_time']}'),
                            _td('${m['result_display'] ?? '*** - ** - ***'}'),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (isOpen ? AppColors.success : AppColors.danger).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isOpen ? AppColors.success : AppColors.danger,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Switch(
                                value: active,
                                onChanged: (v) => _toggleMarketActive(m, v),
                              ),
                            ),
                          ]);
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _statCard(String title, String value, String sub, Color accent) {
    return Container(
      width: 245,
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: accent)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _td(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      );
}
