import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';
import '../widgets/rich_editor.dart';
import 'edit_bid_screen.dart';

/// Dynamic module screen handling Wallet Requests, Bid Reports, Bid Revert,
/// Game Names, Game Rates, and Notifications against PHP API.
class GenericModuleScreen extends StatefulWidget {
  final String title;

  /// 'main', 'starline' or 'gali' games.
  final String category;
  final void Function(int userId)? onOpenUser;
  final String? initialDate;
  final String? initialStatus;
  final String? initialMode;

  const GenericModuleScreen({
    super.key,
    required this.title,
    this.category = 'main',
    this.onOpenUser,
    this.initialDate,
    this.initialStatus,
    this.initialMode,
  });

  @override
  State<GenericModuleScreen> createState() => _GenericModuleScreenState();
}

class _GenericModuleScreenState extends State<GenericModuleScreen> {
  /// ISO date; empty shows every date (wallet lists only).
  String _date = isoToday();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];

  /// Rate form fields per mode_key: "Value 1" pays "Value 2".
  final Map<String, (TextEditingController, TextEditingController)> _rateCtrls = {};
  bool _saving = false;

  // Shared filters for Bid / Winning / Wallet screens
  String _statusFilter = 'all';
  String _modeFilter = 'all';
  int _marketFilterId = 0;
  String _gameTypeFilter = 'all';
  String _sessionFilter = 'all';

  // For Send Notification
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();
  int _notifUserId = 0;
  final _notice = RichEditorController();

  // For Bid Revert & Market dropdowns
  List<Map<String, dynamic>> _markets = [];
  int _revertMarketId = 0;

  /// The bid open in the edit form.
  Map<String, dynamic>? _editing;

  /// Bids of the chosen date and game; null until Submit is pressed.
  List<Map<String, dynamic>>? _revertRows;

  @override
  void initState() {
    super.initState();
    final title = widget.title.toLowerCase();
    // Report pages open on today; request pages open on everything.
    if (title.contains('request')) _date = '';
    if (title == 'auto deposit history') _modeFilter = 'auto';
    if (title == 'add fund report') _modeFilter = 'manual';
    if (widget.initialDate?.isNotEmpty ?? false) _date = widget.initialDate!;
    if (widget.initialStatus?.isNotEmpty ?? false) _statusFilter = widget.initialStatus!;
    if (widget.initialMode?.isNotEmpty ?? false) _modeFilter = widget.initialMode!;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    for (final c in _rateCtrls.values) {
      c.$1.dispose();
      c.$2.dispose();
    }
    super.dispose();
  }

  String get _kind {
    final l = widget.title.toLowerCase();
    if (l.contains('withdraw')) return 'withdraw';
    if (l.contains('fund') || l.contains('deposit')) return 'deposit';
    if (l.contains('bid revert')) return 'revert';
    if (l.contains('game name')) return 'markets';
    if (l.contains('rates')) return 'rates';
    if (l.contains('notice list')) return 'notice_list';
    if (l.contains('notification')) return 'notifications';
    return 'bids';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = AdminApi.instance;
      switch (_kind) {
        case 'deposit':
          final q = <String, String>{'type': 'deposit'};
          if (_statusFilter != 'all') q['status'] = _statusFilter;
          if (_modeFilter != 'all') q['mode'] = _modeFilter;
          if (_date.isNotEmpty) q['date'] = _date;
          final d = await api.get('/admin/wallet-requests', query: q);
          _rows = ((d as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'withdraw':
          final q = <String, String>{'type': 'withdraw'};
          if (_statusFilter != 'all') q['status'] = _statusFilter;
          if (_date.isNotEmpty) q['date'] = _date;
          final w = await api.get('/admin/wallet-requests', query: q);
          _rows = ((w as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'markets':
          final m = await api.get('/admin/markets', query: {'category': widget.category});
          _rows = ((m as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'rates':
          final r = await api.get('/admin/rates');
          _rows = ((r as List?) ?? []).cast<Map<String, dynamic>>();
          for (final rate in _rows) {
            final c =
                _rateCtrls.putIfAbsent('${rate['mode_key']}', () => (TextEditingController(), TextEditingController()));
            c.$1.text = fmtNum(rate['base_amount']);
            c.$2.text = fmtNum(rate['payout_amount']);
          }
          break;
        case 'notifications':
        case 'notice_list':
          final n = await api.get('/notifications');
          _rows = ((n as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'revert':
          final m = await api.get('/admin/markets', query: {'category': widget.category});
          _markets = ((m as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        default:
          if (_markets.isEmpty) {
            final m = await api.get('/admin/markets', query: {'category': widget.category});
            if (m is List) _markets = m.cast<Map<String, dynamic>>();
          }
          final query = <String, String>{'date': _date, 'category': widget.category};
          if (widget.title.toLowerCase().contains('winning')) {
            query['status'] = 'won';
          }
          if (_marketFilterId > 0) query['market_id'] = '$_marketFilterId';
          if (_gameTypeFilter != 'all') query['mode_key'] = _gameTypeFilter;
          if (_sessionFilter != 'all') query['session'] = _sessionFilter;
          final b = await api.get('/admin/reports/bids', query: query);
          _rows = ((b as List?) ?? []).cast<Map<String, dynamic>>();
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _processWallet(int id, String action) async {
    final approve = action == 'approve';
    final ok = await skConfirm(
      context,
      title: approve ? 'Approve Request' : 'Decline Request',
      message: approve
          ? 'Are you sure you want to approve request #$id?'
          : _kind == 'withdraw'
              ? 'Are you sure you want to decline request #$id? The amount will be refunded to the user automatically.'
              : 'Are you sure you want to decline request #$id?',
      yes: approve ? 'Approve' : 'Decline',
      color: approve ? AppColors.success : AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.post('/admin/wallet-requests/$id/process', {'action': action});
      _toast(approve ? 'Request approved' : 'Request declined');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  static const _categoryNames = {'main': 'Market', 'starline': 'Starline', 'gali': 'Galidisswar'};

  /// Whether the game runs on that weekend day; new games do.
  static bool _plays(Map<String, dynamic>? game, String day) => '${game?[day] ?? 1}' == '1';

  Future<void> _openMarketDrawer([Map<String, dynamic>? existing]) async {
    final nameCtrl = TextEditingController(text: '${existing?['name'] ?? ''}');
    final hindiCtrl = TextEditingController(text: '${existing?['name_hindi'] ?? ''}');
    var open = '${existing?['open_time'] ?? ''}';
    var close = '${existing?['close_time'] ?? ''}';
    var category = widget.category;
    var (saturday, sunday) = (_plays(existing, 'open_saturday'), _plays(existing, 'open_sunday'));

    await showSkDrawer(
      context,
      title: existing == null ? 'Add Game' : 'Edit Game',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDrawer) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkField('Game Name', SkInput(nameCtrl, hint: 'Enter Game Name')),
            const SizedBox(height: 16),
            SkField('Game Name Hindi', SkInput(hindiCtrl, hint: 'Enter Game Name In Hindi')),
            const SizedBox(height: 16),
            Row(children: [
              for (final MapEntry(:key, :value) in _categoryNames.entries)
                Expanded(
                  child: SkCheck(
                    value: category == key,
                    radio: true,
                    label: value,
                    // A saved game keeps its type, because its bids and results follow it.
                    enabled: existing == null,
                    onTap: () => setDrawer(() => category = key),
                  ),
                ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: SkCheck(value: saturday, label: 'Saturday', onTap: () => setDrawer(() => saturday = !saturday)),
              ),
              Expanded(
                child: SkCheck(value: sunday, label: 'Sunday', onTap: () => setDrawer(() => sunday = !sunday)),
              ),
            ]),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: SkField('Open Time', SkTime(value: open, onChanged: (v) => setDrawer(() => open = v)))),
                const SizedBox(width: kGap),
                Expanded(
                    child: SkField('Close Time', SkTime(value: close, onChanged: (v) => setDrawer(() => close = v)))),
              ],
            ),
            if (category != 'main') ...[
              const SizedBox(height: 6),
              const Text(
                'Players can bid until the Open Time. For an Open Time before 6 AM, '
                'bids start at 6 AM the day before.',
                style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: 16),
            Row(children: [
              SkButton('Submit', onPressed: () {
                if (nameCtrl.text.trim().isEmpty || open.isEmpty || close.isEmpty) {
                  _toast('Enter the game name, open time and close time');
                  return;
                }
                Navigator.of(ctx).pop();
                _saveMarket(
                  id: existing?['id'],
                  name: nameCtrl.text.trim(),
                  open: open,
                  close: close,
                  hindi: hindiCtrl.text.trim(),
                  category: category,
                  days: (saturday, sunday),
                  active: existing == null || existing['is_active'] == 1 || existing['is_active'] == true,
                );
              }),
              const SizedBox(width: 8),
              SkButton('Reset', color: AppColors.danger, onPressed: () {
                setDrawer(() {
                  nameCtrl.text = '${existing?['name'] ?? ''}';
                  hindiCtrl.text = '${existing?['name_hindi'] ?? ''}';
                  open = '${existing?['open_time'] ?? ''}';
                  close = '${existing?['close_time'] ?? ''}';
                  category = widget.category;
                  saturday = _plays(existing, 'open_saturday');
                  sunday = _plays(existing, 'open_sunday');
                });
              }),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _saveMarket({
    Object? id,
    required String name,
    required String open,
    required String close,
    String? hindi,
    String? category,
    (bool, bool)? days,
    required bool active,
  }) async {
    try {
      await AdminApi.instance.post('/admin/markets', {
        if (id != null) 'id': id,
        'name': name,
        'open_time': open,
        'close_time': close,
        if (hindi != null) 'name_hindi': hindi,
        'category': category ?? widget.category,
        if (days != null) ...{'open_saturday': days.$1, 'open_sunday': days.$2},
        'is_active': active,
      });
      _toast(category == null || category == widget.category
          ? 'Game saved'
          : 'Game saved in ${category == 'main' ? 'Games Management' : category == 'gali' ? 'Galidesawar' : 'Starline Management'}');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  /// The Market Status switch opens or closes betting without hiding the game.
  Future<void> _setBetting(Map<String, dynamic> m) async {
    final on = '${m['betting_on'] ?? 1}' != '1';
    try {
      await AdminApi.instance.patch('/admin/markets/${m['id']}/betting', {'on': on});
      if (mounted) setState(() => m['betting_on'] = on ? 1 : 0);
      _toast('${m['name']} betting is ${on ? 'on' : 'off'}');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _deleteMarket(Map<String, dynamic> m) async {
    final ok = await skConfirm(
      context,
      title: 'Delete Game',
      message: 'Are you sure you want to delete ${m['name']}? It will be removed from the app. '
          'Old bids and results stay in the reports.',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.delete('/admin/markets/${m['id']}');
      _toast('Game deleted');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _toggleMarket(Map<String, dynamic> m, bool active) async {
    final ok = await skConfirm(
      context,
      title: active ? 'Activate Game' : 'Inactivate Game',
      message: 'Are you sure you want to make ${m['name']} ${active ? 'active' : 'inactive'}?',
      color: active ? AppColors.success : AppColors.danger,
    );
    if (!ok) return;
    await _saveMarket(
      id: m['id'],
      name: '${m['name']}',
      open: '${m['open_time']}',
      close: '${m['close_time']}',
      active: active,
    );
  }

  /// Saves only the rates that were edited.
  Future<void> _saveRates() async {
    final changes = <Map<String, dynamic>>[];
    for (final r in _rows) {
      final c = _rateCtrls['${r['mode_key']}']!;
      final base = double.tryParse(c.$1.text.trim());
      final payout = double.tryParse(c.$2.text.trim());
      if (base == null || base < 1 || payout == null || payout <= 0) {
        _toast('Enter valid values for ${r['title']}');
        return;
      }
      if (base != double.tryParse('${r['base_amount']}') || payout != double.tryParse('${r['payout_amount']}')) {
        changes.add({'mode_key': r['mode_key'], 'base_amount': base, 'payout_amount': payout});
      }
    }
    if (changes.isEmpty) {
      _toast('No changes to save');
      return;
    }
    setState(() => _saving = true);
    var saved = 0;
    try {
      for (final c in changes) {
        await AdminApi.instance.put('/admin/rates', c);
        saved++;
      }
      _toast('$saved rate(s) updated');
    } catch (e) {
      _toast('$saved of ${changes.length} rates updated. $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _load();
  }

  Future<void> _revertBids() async {
    final game = _markets.firstWhere((m) => '${m['id']}' == '$_revertMarketId', orElse: () => const {})['name'];
    final ok = await skConfirm(
      context,
      title: 'Remove All Bets & Money Return',
      message: 'Remove all bids of $game on ${fmtDay(_date)} and return the money to the users? '
          'Any winning already paid on them will be taken back.',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      final res = await AdminApi.instance.post('/admin/results/revert', {
        'market_id': _revertMarketId,
        'result_date': _date,
        'session': 'all',
      });
      _toast('${res['reverted_count'] ?? 0} bid(s) removed and money returned');
      _loadRevertBids();
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _deleteBid(Map<String, dynamic> b) async {
    final refund = b['status'] == 'reverted'
        ? 'Its money has already been returned.'
        : '${fmtNum(b['points'])} points will be returned to the user'
            '${b['status'] == 'won' ? ' and the winning of ${fmtNum(b['won_amount'])} taken back' : ''}.';
    final ok = await skConfirm(
      context,
      title: 'Delete Bid',
      message: 'Are you sure you want to delete this bid of ${b['user_name']}? $refund',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.delete('/admin/bids/${b['id']}');
      _toast('Bid deleted');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  /// True when it was sent. [userId] 0 sends it to everyone.
  Future<bool> _sendNotification(String title, String body, {int userId = 0}) async {
    try {
      await AdminApi.instance
          .post('/admin/notifications', {'title': title, 'body': body, if (userId > 0) 'user_id': userId});
      _toast('Notification sent');
      _load();
      return true;
    } catch (e) {
      _toast('$e');
      return false;
    }
  }

  Future<void> _deleteNotification(Map<String, dynamic> n) async {
    final ok = await skConfirm(
      context,
      title: 'Delete Notification',
      message: 'Are you sure you want to delete "${n['title']}"? It will be removed from the app too.',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.delete('/admin/notifications/${n['id']}');
      _toast('Notification deleted');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  /// Every player, for the User Type list.
  Future<List<(int, String)>> _loadUserOptions() async {
    final out = <(int, String)>[];
    for (var page = 1;; page++) {
      final data = await AdminApi.instance.get('/admin/users', query: {'page': '$page', 'limit': '100'});
      final items = (data['items'] as List?) ?? const [];
      out.addAll([for (final u in items) (int.parse('${u['id']}'), '${u['name']} ( ${u['mobile']} )')]);
      if (items.length < 100) return out;
    }
  }

  Future<void> _openPushDrawer() async {
    _notifTitleCtrl.clear();
    _notifBodyCtrl.clear();
    _notifUserId = 0;
    var users = const <(int, String)>[];
    try {
      users = await _loadUserOptions();
    } catch (e) {
      _toast('$e');
    }
    if (!mounted) return;
    await showSkDrawer(
      context,
      title: 'Push Notification',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDrawer) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(
              widthFactor: 0.5,
              child: SkField(
                'User Type',
                SkSelect<int>(
                  value: _notifUserId,
                  items: [(0, 'All'), ...users],
                  onChanged: (v) => setDrawer(() => _notifUserId = v ?? 0),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SkField('Notification Title', SkInput(_notifTitleCtrl, hint: 'Enter Title')),
            const SizedBox(height: 16),
            SkField('Notification Desc', SkInput(_notifBodyCtrl, hint: 'Enter Notification Desc')),
            const SizedBox(height: 16),
            Row(children: [
              SkButton('Submit', onPressed: () async {
                final (title, body) = (_notifTitleCtrl.text.trim(), _notifBodyCtrl.text.trim());
                if (title.isEmpty) return _toast("Title can't be blank");
                if (body.isEmpty) return _toast("Desc can't be blank");
                if (await _sendNotification(title, body, userId: _notifUserId) && ctx.mounted) {
                  Navigator.of(ctx).pop();
                }
              }),
              const SizedBox(width: 8),
              SkButton('Reset', color: AppColors.danger, onPressed: () {
                _notifTitleCtrl.clear();
                _notifBodyCtrl.clear();
                setDrawer(() => _notifUserId = 0);
              }),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _openNoticeDrawer() {
    var resets = 0;
    _notice.load(html: '', lines: const []);
    return showSkDrawer(
      context,
      title: 'Add Notification',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDrawer) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkField('Notification Title', RichEditor(_notice, key: ValueKey(resets))),
            const SizedBox(height: 16),
            Row(children: [
              SkButton('Submit', onPressed: () async {
                final text = (_notice.text ?? '').trim();
                if (text.isEmpty) return _toast("Title can't be blank");
                final (title, body) = _splitNotice(text);
                if (await _sendNotification(title, body) && ctx.mounted) Navigator.of(ctx).pop();
              }),
              const SizedBox(width: 8),
              SkButton('Reset', color: AppColors.danger, onPressed: () {
                setDrawer(() {
                  resets++;
                  _notice.clear();
                });
              }),
            ]),
          ],
        ),
      ),
    );
  }

  /// The app shows a heading and text: the first line is the heading, unless it is too long for one.
  static (String, String) _splitNotice(String text) {
    final lines = text.split('\n');
    final first = lines.first.trim();
    return first.length <= 140
        ? (first, lines.skip(1).join('\n').trim())
        : ('${first.substring(0, 60).trim()}...', text);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SkLoadingCard();
    return switch (_kind) {
      'revert' => _buildRevert(),
      'notice_list' => _buildNoticeList(),
      'notifications' => _buildSendNotification(),
      'markets' => _buildMarkets(),
      'rates' => _buildRates(),
      'deposit' => _buildDeposits(),
      'withdraw' => _buildWithdraws(),
      _ => _buildBids(),
    };
  }

  VoidCallback? _userTap(Map<String, dynamic> row) {
    final id = int.tryParse('${row['user_id'] ?? 0}') ?? 0;
    return id > 0 && widget.onOpenUser != null ? () => widget.onOpenUser!(id) : null;
  }

  Widget _limitNote(int limit) => _rows.length < limit
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Showing the latest $limit records only.',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        );

  // -- Bid / winning reports -------------------------------------------------

  static const _gameTypes = [
    ('all', 'All Games'),
    ('single_digits', 'Single Digit'),
    ('single_pana', 'Single Pana'),
    ('double_pana', 'Double Pana'),
    ('triple_paana', 'Triple Pana'),
    // Starline has only the ones above.
    ('jodi', 'Jodi Digit'),
    ('half_sangam', 'Half Sangam'),
    ('full_sangam', 'Full Sangam'),
    ('left_digit', 'Left Digit'),
    ('right_digit', 'Right Digit'),
  ];

  Widget _buildBids() {
    final editing = _editing;
    if (editing != null) {
      return EditBidScreen(
        bid: editing,
        onDone: (saved) {
          setState(() => _editing = null);
          if (saved) _load();
        },
      );
    }
    final winning = widget.title.toLowerCase().contains('winning');
    final q = _searchCtrl.text.trim().toLowerCase();
    final rows = q.isEmpty
        ? _rows
        : _rows
            .where((b) => ['user_name', 'mobile', 'market_name', 'number_val']
                .any((k) => '${b[k] ?? ''}'.toLowerCase().contains(q)))
            .toList();

    return Column(
      children: [
        SkCard.filter(
          title: winning ? 'Select Game' : 'Bid History Report',
          child: SkGrid(cols: [
            SkCol(
              2,
              SkField(
                  winning ? 'Result Date' : 'Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v))),
            ),
            SkCol(
              2,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _marketFilterId,
                  items: marketOptions(_markets, all: winning ? 'All Games' : 'ALL Game'),
                  onChanged: (v) => setState(() => _marketFilterId = v ?? 0),
                ),
              ),
            ),
            SkCol(
              2,
              SkField(
                'Game Type',
                SkSelect<String>(
                  value: _gameTypeFilter,
                  items: widget.category == 'starline' ? _gameTypes.sublist(0, 5) : _gameTypes,
                  onChanged: (v) => setState(() => _gameTypeFilter = v ?? 'all'),
                ),
              ),
            ),
            SkCol(
              2,
              SkField(
                'Session',
                SkSelect<String>(
                  value: _sessionFilter,
                  items: [
                    ('all', 'All'),
                    if (widget.category == 'main') ...[('open', 'Open'), ('close', 'Close')],
                  ],
                  onChanged: (v) => setState(() => _sessionFilter = v ?? 'all'),
                ),
              ),
            ),
            SkCol(2, SkButton(winning ? 'GET REPORT' : 'Submit', block: true, onPressed: _load)),
          ]),
        ),
        const SizedBox(height: kGap),
        winning ? _buildWinningList(rows) : _buildBidList(rows),
      ],
    );
  }

  Widget _buildBidList(List<Map<String, dynamic>> rows) => SkCard(
        title: 'Bid History List',
        titleGap: 28.5,
        bottom: 36,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.4875,
                child: SkInput(_searchCtrl, hint: 'Search', onChanged: (_) => setState(() {})),
              ),
            ),
            const SizedBox(height: 20.5),
            SkTable(
              // Narrow enough for the Action column to show on a laptop without scrolling.
              minWidth: isPhone(context) ? 1100 : 900,
              headers: const [
                'Name',
                'Mobile',
                'Bid\nDate',
                'Bid\nTime',
                'Game\nName',
                'Game\nType',
                'Session',
                'Open\nDigit',
                'Close\nDigit',
                'Open\nPaana',
                'Close\nPanna',
                'Points',
                'Status',
                'Action',
              ],
              rows: [
                for (final b in rows)
                  [
                    SkLink('${b['user_name'] ?? ''}', onTap: _userTap(b)),
                    '${b['mobile'] ?? ''}',
                    fmtDay(b['bid_date']).replaceFirst(RegExp(r'\u00A0(?=\d{4})'), '\n'),
                    fmtClock(b['created_at']),
                    '${b['market_name'] ?? ''}',
                    fmtMode(b['mode_key']),
                    b['session'] == 'full' ? '' : fmtMode(b['session']),
                    ...bidNumberCells(b),
                    fmtNum(b['points']),
                    _bidStatus(b['status']),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SkButton('Delete', color: AppColors.success, onPressed: () => _deleteBid(b)),
                        SkButton(
                          'Edit Bid',
                          color: AppColors.danger,
                          onPressed: b['status'] == 'pending'
                              ? () => setState(() => _editing = b)
                              : () => _toast('Result is already declared for this bid, so it cannot be edited'),
                        ),
                      ],
                    ),
                  ],
              ],
            ),
            _limitNote(300),
          ],
        ),
      );

  static String _bidStatus(Object? status) => switch ('$status') {
        'won' => 'Win',
        'lost' => 'Loss',
        'reverted' => 'Reverted',
        _ => '-',
      };

  Widget _buildWinningList(List<Map<String, dynamic>> rows) {
    final total = _rows.fold<double>(0, (s, b) => s + (double.tryParse('${b['won_amount'] ?? 0}') ?? 0));
    return SkCard(
      title: 'Winning History List',
      titleGap: 30.5,
      bottom: 36,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkTable(
            minWidth: 940,
            headers: const [
              '#',
              'Date',
              'User',
              'Mobile',
              'Game',
              'Game Type',
              'Session',
              'Open Digit',
              'Close Digit',
              'Open Paana',
              'Close Panna',
              'Amount',
              'Wonamount',
            ],
            rows: [
              for (final (i, b) in rows.indexed)
                [
                  '${i + 1}',
                  fmtDay(b['bid_date']),
                  SkLink('${b['user_name'] ?? ''}', onTap: _userTap(b)),
                  '${b['mobile'] ?? ''}',
                  '${b['market_name'] ?? ''}',
                  fmtMode(b['mode_key']),
                  b['session'] == 'full' ? '' : fmtMode(b['session']),
                  ...bidNumberCells(b),
                  fmtNum(b['points']),
                  fmtNum(b['won_amount']),
                ],
              [
                '',
                '',
                '',
                '',
                '',
                Text.rich(
                  TextSpan(text: 'Total Winning : ', children: [
                    TextSpan(text: fmtNum(total), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
                '',
                '',
                '',
                '',
                '',
                '',
                '',
              ],
            ],
          ),
          _limitNote(300),
        ],
      ),
    );
  }

  // -- Deposits --------------------------------------------------------------

  Widget _buildDeposits() {
    final request = widget.title == 'Fund Request';
    final listTitle = request
        ? 'Deposit Request List'
        : _modeFilter == 'auto'
            ? 'Auto Deposit History'
            : 'Manual Deposit History';
    // Deposits are approved by the server. The buttons only show for requests left pending from before that.
    final actions = _rows.any((r) => r['status'] == 'pending');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkDateFilterBar(
          value: _date,
          bleed: !request,
          onChanged: (v) => setState(() => _date = v),
          onFilter: _load,
          onClear: () {
            _date = '';
            _statusFilter = 'all';
            if (request) _modeFilter = 'all';
            _load();
          },
        ),
        SkCard(
          inset: request ? 12 : 0,
          title: listTitle,
          titleGap: request ? 7 : 16.5,
          bottom: 36,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkTable(
                headers: ['#', 'User Name', 'Mobile', 'Amount', 'Date', 'Status', if (actions) 'Action'],
                rows: [
                  for (final (i, r) in _rows.indexed)
                    [
                      '${i + 1}',
                      SkLink('${r['user_name'] ?? ''}', onTap: _userTap(r)),
                      SkMobile('${r['mobile'] ?? ''}'),
                      fmtNum(r['amount']),
                      fmtDateTime(r['created_at']),
                      SkBadge.request(r['status'], darkText: true),
                      if (actions) r['status'] == 'pending' ? _walletActions(r) : '',
                    ],
                ],
              ),
              _limitNote(200),
            ],
          ),
        ),
      ],
    );
  }

  // -- Withdrawals -----------------------------------------------------------

  Widget _buildWithdraws() {
    final report = widget.title.toLowerCase().contains('report');
    final table = SkTable(
      minWidth: 720,
      headers: const ['#', 'Name', 'Mobile', 'Amount', 'Date', 'Remark', 'Status', 'Action'],
      empty: 'No Withdraw Found',
      rows: [
        for (final (i, r) in _rows.indexed)
          [
            '${i + 1}',
            SkLink('${r['user_name'] ?? ''}', onTap: _userTap(r)),
            report ? '${r['mobile'] ?? ''}' : SkMobile('${r['mobile'] ?? ''}'),
            report ? _rupees(r['amount']) : fmtNum(r['amount']),
            fmtDateTime(r['created_at'], separator: '\n'),
            Text(
              ['${r['payout_detail'] ?? ''}', if ('${r['method'] ?? ''}'.isNotEmpty) '( ${fmtMode(r['method'])} )']
                  .where((t) => t.isNotEmpty)
                  .join('\n'),
              style: const TextStyle(fontSize: 11.05, height: 1.5),
            ),
            SkBadge.request(r['status']),
            report && r['status'] != 'pending' ? _doneButton(r['status']) : _walletActions(r),
          ],
      ],
    );

    if (!report) {
      return SkCard(
        title: 'Withdraw Request List',
        bottom: 36,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [table, _limitNote(200)]),
      );
    }

    final paid = _rows
        .where((r) => r['status'] == 'approved')
        .fold<double>(0, (s, r) => s + (double.tryParse('${r['amount'] ?? 0}') ?? 0));
    return Column(
      children: [
        SkCard.filter(
          title: 'Withdraw Report',
          bottom: 36,
          child: SkGrid(cols: [
            SkCol(2, SkField('Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
            SkCol(2, SkButton('Submit', block: true, onPressed: _load)),
            SkCol(
              2,
              SkButton('Clear', block: true, color: AppColors.danger, onPressed: () {
                _date = isoToday();
                _load();
              }),
            ),
          ]),
        ),
        const SizedBox(height: kGap),
        SkCard(
          title: 'Withdraw Request List',
          bottom: 26,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkGrid(cols: [
                SkCol(
                  4,
                  Container(
                    height: 79,
                    padding: const EdgeInsets.fromLTRB(16, 15, 16, 0),
                    decoration: skoteCardDecoration().copyWith(color: AppColors.success),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Withdraw (${fmtDay(_date)})',
                            style: const TextStyle(fontSize: 13, height: 1.2, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 5),
                        Text(_rupees(paid),
                            style: const TextStyle(fontSize: 22.75, height: 1.2, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 46.5),
              table,
              _limitNote(200),
            ],
          ),
        ),
      ],
    );
  }

  /// "₹ 1,500.00"
  static String _rupees(Object? amount) {
    final fixed = (double.tryParse('$amount') ?? 0).toStringAsFixed(2);
    return '₹\u00A0${fixed.replaceAllMapped(RegExp(r'\B(?=(\d{3})+\.)'), (_) => ',')}';
  }

  static Widget _doneButton(Object? status) => status == 'approved'
      ? const SkButton('Success', size: SkSize.small, color: AppColors.success, onPressed: null)
      : const SkButton('Decline', size: SkSize.small, color: AppColors.danger, onPressed: null);

  Widget _walletActions(Map<String, dynamic> r) {
    final id = int.tryParse('${r['id']}') ?? 0;
    final pending = r['status'] == 'pending';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SkButton('Accept', color: AppColors.success, onPressed: pending ? () => _processWallet(id, 'approve') : null),
        SkButton('Decline', color: AppColors.danger, onPressed: pending ? () => _processWallet(id, 'reject') : null),
      ],
    );
  }

  // -- Bid revert ------------------------------------------------------------

  Widget _buildRevert() {
    return Column(
      children: [
        SkCard.filter(
          title: 'Bid Revert Report',
          child: SkGrid(cols: [
            SkCol(2, SkField('Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
            SkCol(
              4,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _revertMarketId,
                  items: marketOptions(_markets),
                  hint: '-Select Game Name-',
                  onChanged: (v) => setState(() {
                    _revertMarketId = v ?? 0;
                    _revertRows = null;
                  }),
                ),
              ),
            ),
            SkCol(2, SkButton('Submit', block: true, onPressed: _loadRevertBids)),
          ]),
        ),
        const SizedBox(height: kGap),
        SkCard(
          title: 'List',
          bottom: _revertRows == null ? 20 : 36,
          child: _revertRows == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_revertRows!.isNotEmpty)
                      SkButton('Remove All Bets & Money Return', color: AppColors.success, onPressed: _revertBids),
                    SkTable(
                      minWidth: 860,
                      headers: const [
                        'User Name',
                        'Game Name',
                        'Game Type',
                        'Session',
                        'Open Digit',
                        'Close Digit',
                        'Close Panna',
                        'Open Paana',
                        'Time',
                        'Points',
                      ],
                      empty: 'No bids found',
                      rows: [for (final b in _revertRows!) _revertRow(b)],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Object> _revertRow(Map<String, dynamic> b) {
    final [openDigit, closeDigit, openPana, closePana] = bidNumberCells(b);
    return [
      SkLink('${b['user_name'] ?? ''} - ${b['mobile'] ?? ''}', onTap: _userTap(b)),
      '${b['market_name'] ?? ''}',
      fmtMode(b['mode_key']),
      b['session'] == 'full' ? '' : fmtMode(b['session']),
      openDigit,
      closeDigit,
      closePana,
      openPana,
      fmtClock(b['created_at']),
      fmtNum(b['points']),
    ];
  }

  /// Shows the bids first; nothing is returned until the list's button is confirmed.
  Future<void> _loadRevertBids() async {
    if (_revertMarketId <= 0 || _date.isEmpty) return _toast('Please select a date and a game');
    try {
      final bids = await AdminApi.instance.get('/admin/reports/bids', query: {
        'date': _date,
        'market_id': '$_revertMarketId',
        'category': widget.category,
      });
      final rows = ((bids as List?) ?? []).cast<Map<String, dynamic>>();
      if (mounted) setState(() => _revertRows = rows.where((b) => b['status'] != 'reverted').toList());
    } catch (e) {
      _toast('$e');
    }
  }

  // -- Games -----------------------------------------------------------------

  Widget _buildMarkets() {
    String hhmm(Object? t) => '${t ?? ''}'.length >= 5 ? '$t'.substring(0, 5) : '${t ?? ''}';
    return SkCard(
      title: 'Game Name List',
      trailing: SkButton('Add Game', size: SkSize.small, onPressed: () => _openMarketDrawer()),
      titleGap: 7.5,
      bottom: 36,
      child: SkTable(
        minWidth: 900,
        headers: const [
          '#',
          'Game Name',
          'Game Name Hindi',
          'Market',
          'Open Time',
          'Close Time',
          'Status',
          'Market Status',
          'Action',
        ],
        rows: [
          for (final (i, m) in _rows.indexed) _marketRow(i, m, hhmm),
        ],
      ),
    );
  }

  List<Object> _marketRow(int i, Map<String, dynamic> m, String Function(Object?) hhmm) {
    final active = m['is_active'] == 1 || m['is_active'] == true;
    return [
      '${i + 1}',
      '${m['name']}',
      '${m['name_hindi'] ?? '-'}',
      _categoryNames[widget.category]!,
      hhmm(m['open_time']),
      hhmm(m['close_time']),
      active ? const SkBadge('Active', AppColors.success) : const SkBadge('Inactive', AppColors.danger),
      Tooltip(
        message: '${m['status_label'] ?? ''}',
        child: SkCheck(value: '${m['betting_on'] ?? 1}' == '1', onTap: () => _setBetting(m)),
      ),
      SizedBox(
        height: 27.5,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SkButton('Edit',
                size: SkSize.tiny, outline: true, color: AppColors.info, onPressed: () => _openMarketDrawer(m)),
            const SizedBox(width: 4),
            SkButton(
              active ? 'Inactive' : 'Active',
              size: SkSize.tiny,
              outline: true,
              color: active ? AppColors.danger : AppColors.success,
              onPressed: () => _toggleMarket(m, !active),
            ),
            const SizedBox(width: 4),
            SkButton('Delete',
                size: SkSize.tiny, outline: true, color: AppColors.info, onPressed: () => _deleteMarket(m)),
          ],
        ),
      ),
    ];
  }

  Widget _buildRates() {
    return SkFormCard(sections: [
      [
        if (_rows.isEmpty) const Text('No game rates found', style: TextStyle(fontSize: 13)),
        SkGrid(cols: [
          for (final r in _rows) ...[
            SkCol(
              6,
              SkField.form('${r['title']} Value 1', SkInput(_rateCtrls['${r['mode_key']}']!.$1, number: true)),
            ),
            SkCol(
              6,
              SkField.form('${r['title']} Value 2', SkInput(_rateCtrls['${r['mode_key']}']!.$2, number: true)),
            ),
          ],
        ]),
        if (_rows.isNotEmpty) ...[
          const SizedBox(height: 15.5),
          SkButton(_saving ? 'Saving...' : 'Submit', onPressed: _saving ? null : _saveRates),
        ],
      ],
    ]);
  }

  // -- Notices ---------------------------------------------------------------

  Widget _buildSendNotification() => SkCard(
        title: 'Push Notification',
        titleGap: 0,
        trailing: SkButton('Push notifications', size: SkSize.small, onPressed: _openPushDrawer),
        child: const SizedBox.shrink(),
      );

  Widget _buildNoticeList() => SkCard(
        title: 'Notification List',
        trailing: SkButton('Add Notification', size: SkSize.small, onPressed: _openNoticeDrawer),
        titleGap: 7.5,
        bottom: 36,
        child: SkTable(
          headers: const ['#', 'Title', 'Date & Time', 'Action'],
          rows: [
            for (final (i, n) in _rows.indexed)
              [
                '${i + 1}',
                Tooltip(
                  message: '${n['body'] ?? ''}',
                  child: Text('${n['title'] ?? ''}', style: const TextStyle(fontSize: 13, height: 1.5)),
                ),
                fmtDateTime(n['created_at']),
                SkButton('Delete',
                    size: SkSize.tiny, outline: true, color: AppColors.danger, onPressed: () => _deleteNotification(n)),
              ],
          ],
        ),
      );
}
