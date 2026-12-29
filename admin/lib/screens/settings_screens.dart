import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Dedicated clean Skote forms for:
/// - Main Settings (no contact fields mixed in)
/// - Contact Settings (pure contact fields)
/// - How To Play (YouTube URL + dynamic steps list)
/// - Slider Images (URL list + preview)
/// - Withdraw Days (Monday-Sunday Active/Inactive)
class AdminSettingsScreen extends StatefulWidget {
  final String title;
  const AdminSettingsScreen({super.key, required this.title});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _loading = true;
  bool _saving = false;
  Map<String, dynamic> _all = {};

  // Main settings controllers
  final _minDeposit = TextEditingController();
  final _bonusMin = TextEditingController();
  final _bonusPct = TextEditingController();
  final _minWithdraw = TextEditingController();
  final _upiId = TextEditingController();
  final _marquee = TextEditingController();
  final _withdrawMarquee = TextEditingController();
  final _shareLink = TextEditingController();

  // Contact settings controllers
  final _waHome = TextEditingController();
  final _waSupport = TextEditingController();
  final _callNo = TextEditingController();
  final _email = TextEditingController();
  final _telegram = TextEditingController();

  // How to play
  final _youtubeUrl = TextEditingController();
  final List<TextEditingController> _stepCtrls = [];

  // Slider images
  final _newSlideCtrl = TextEditingController();
  List<String> _sliders = [];

  // Withdraw days
  static const _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final Map<String, bool> _daysEnabled = {for (final d in _weekDays) d: true};

  String get _mode {
    final l = widget.title.toLowerCase();
    if (l.contains('contact')) return 'contact';
    if (l.contains('how to play')) return 'how_to_play';
    if (l.contains('slider')) return 'sliders';
    if (l.contains('withdraw day')) return 'withdraw_days';
    return 'main';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _minDeposit, _bonusMin, _bonusPct, _minWithdraw, _upiId,
      _marquee, _withdrawMarquee, _shareLink,
      _waHome, _waSupport, _callNo, _email, _telegram,
      _youtubeUrl, _newSlideCtrl, ..._stepCtrls,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await AdminApi.instance.get('/settings');
      if (res is Map<String, dynamic>) {
        _all = res;
        final main = Map<String, dynamic>.from((res['main'] as Map?) ?? {});
        _minDeposit.text = '${main['min_deposit'] ?? 100}';
        _bonusMin.text = '${main['bonus_min_deposit'] ?? 2000}';
        _bonusPct.text = '${main['bonus_percent'] ?? 5}';
        _minWithdraw.text = '${main['min_withdraw'] ?? 1000}';
        _upiId.text = '${main['upi_id'] ?? ''}';
        _marquee.text = '${main['marquee_text'] ?? ''}';
        _withdrawMarquee.text = '${main['withdraw_marquee'] ?? ''}';
        _shareLink.text = '${main['share_link'] ?? ''}';

        final contact = Map<String, dynamic>.from((res['contact'] as Map?) ?? {});
        _waHome.text = '${contact['whatsapp_home'] ?? ''}';
        _waSupport.text = '${contact['whatsapp_support'] ?? ''}';
        _callNo.text = '${contact['call_number'] ?? ''}';
        _email.text = '${contact['email'] ?? ''}';
        _telegram.text = '${contact['telegram_url'] ?? ''}';

        final how = Map<String, dynamic>.from((res['how_to_play'] as Map?) ?? {});
        _youtubeUrl.text = '${how['youtube_url'] ?? ''}';
        for (final c in _stepCtrls) {
          c.dispose();
        }
        _stepCtrls.clear();
        final steps = (how['steps'] as List?) ?? [];
        if (steps.isEmpty) {
          _stepCtrls.add(TextEditingController());
        } else {
          for (final s in steps) {
            _stepCtrls.add(TextEditingController(text: '$s'));
          }
        }

        final sl = Map<String, dynamic>.from((res['sliders'] as Map?) ?? {});
        _sliders = ((sl['images'] as List?) ?? []).map((e) => '$e').toList();

        final wd = Map<String, dynamic>.from((res['withdraw_days'] as Map?) ?? {});
        for (final d in _weekDays) {
          _daysEnabled[d] = wd[d] != false && wd[d] != 0;
        }
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(String key, Map<String, dynamic> value) async {
    setState(() => _saving = true);
    try {
      await AdminApi.instance.put('/admin/settings', {
        'setting_key': key,
        'value': value,
      });
      _toast('${widget.title} saved successfully');
      await _load();
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) => _loading ? const SkLoadingCard() : _buildForm();

  Widget _buildForm() {
    switch (_mode) {
      case 'contact':
        return _buildContactForm();
      case 'how_to_play':
        return _buildHowToPlayForm();
      case 'sliders':
        return _buildSlidersForm();
      case 'withdraw_days':
        return _buildWithdrawDaysForm();
      default:
        return _buildMainSettingsForm();
    }
  }

  Widget _buildMainSettingsForm() {
    return _card(
      [
        _columns(4, [
          _field('Minimum Deposit (₹)', _minDeposit, number: true),
          _field('Minimum Withdraw (₹)', _minWithdraw, number: true),
          _field('Bonus Min Deposit (₹)', _bonusMin, number: true),
          _field('Bonus Percent (%)', _bonusPct, number: true),
          _field('UPI ID (for QR / Auto Pay)', _upiId),
          _field('App Share Link', _shareLink),
        ]),
        const SizedBox(height: 16),
        _field('Home Marquee Text', _marquee, maxLines: 2),
        const SizedBox(height: 16),
        _field('Withdraw Screen Marquee Text', _withdrawMarquee, maxLines: 2),
        const SizedBox(height: 18),
        _saveButton(() {
          final existing = Map<String, dynamic>.from((_all['main'] as Map?) ?? {});
          existing.addAll({
            'min_deposit': int.tryParse(_minDeposit.text.trim()) ?? 100,
            'min_withdraw': int.tryParse(_minWithdraw.text.trim()) ?? 1000,
            'bonus_min_deposit': int.tryParse(_bonusMin.text.trim()) ?? 2000,
            'bonus_percent': int.tryParse(_bonusPct.text.trim()) ?? 5,
            'upi_id': _upiId.text.trim(),
            'share_link': _shareLink.text.trim(),
            'marquee_text': _marquee.text.trim(),
            'withdraw_marquee': _withdrawMarquee.text.trim(),
          });
          _save('main', existing);
        }),
      ],
    );
  }

  Widget _buildContactForm() {
    return _card(
      [
        _columns(4, [
          _field('WhatsApp Number (Home)', _waHome, number: true),
          _field('WhatsApp Number (Support)', _waSupport, number: true),
          _field('Call / Helpline Number', _callNo, number: true),
          _field('Support Email', _email),
          _field('Telegram Channel URL', _telegram),
        ]),
        const SizedBox(height: 18),
        _saveButton(() {
          final existing = Map<String, dynamic>.from((_all['contact'] as Map?) ?? {});
          existing.addAll({
            'whatsapp_home': _waHome.text.trim(),
            'whatsapp_support': _waSupport.text.trim(),
            'call_number': _callNo.text.trim(),
            'email': _email.text.trim(),
            'telegram_url': _telegram.text.trim(),
          });
          _save('contact', existing);
        }),
      ],
    );
  }

  Widget _buildHowToPlayForm() {
    return _card(
      [
        _field('Youtube Video URL ( How To Play )', _youtubeUrl),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('How to Play Content', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            SkButton('Add Step',
                small: true, onPressed: () => setState(() => _stepCtrls.add(TextEditingController()))),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _stepCtrls.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _field('Step ${i + 1}', _stepCtrls[i])),
              const SizedBox(width: 8),
              SkButton(
                'Delete',
                outline: true,
                color: AppColors.danger,
                onPressed: _stepCtrls.length <= 1
                    ? null
                    : () => setState(() {
                          _stepCtrls[i].dispose();
                          _stepCtrls.removeAt(i);
                        }),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        _saveButton(() {
          final steps = _stepCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
          _save('how_to_play', {
            'youtube_url': _youtubeUrl.text.trim(),
            'steps': steps,
          });
        }),
      ],
    );
  }

  Widget _buildSlidersForm() {
    return SkCard(
      title: 'Slider Image List',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkGrid(cols: [
            SkCol(8, _field('Image URL (https://...)', _newSlideCtrl)),
            SkCol(
              3,
              SkButton('Add Slider Image', block: true, onPressed: () {
                final url = _newSlideCtrl.text.trim();
                if (url.isEmpty) return;
                setState(() {
                  _sliders.add(url);
                  _newSlideCtrl.clear();
                });
              }),
            ),
          ]),
          const SizedBox(height: 20),
          SkTable(
            minWidth: 520,
            headers: const ['#', 'Slider Image', 'Image URL', 'Action'],
            empty: 'No slider images added yet',
            rows: [
              for (final (i, url) in _sliders.indexed)
                [
                  '${i + 1}',
                  SizedBox(
                    width: 120,
                    height: 44,
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.broken_image_outlined, color: AppColors.textMuted),
                    ),
                  ),
                  url,
                  SkButton('Delete',
                      small: true,
                      outline: true,
                      color: AppColors.danger,
                      onPressed: () => setState(() => _sliders.removeAt(i))),
                ],
            ],
          ),
          const SizedBox(height: 20),
          _saveButton(() => _save('sliders', {'images': _sliders})),
        ],
      ),
    );
  }

  Widget _buildWithdrawDaysForm() {
    return _card([
      for (final d in _weekDays)
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: SkField(
              d,
              SkSelect<bool>(
                value: _daysEnabled[d] ?? true,
                items: const [(true, 'Active'), (false, 'Inactive')],
                onChanged: (v) => setState(() => _daysEnabled[d] = v ?? false),
              ),
            ),
          ),
        ),
      _saveButton(() => _save('withdraw_days', Map<String, dynamic>.from(_daysEnabled))),
    ]);
  }

  Widget _card(List<Widget> children) => SkCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _columns(int span, List<Widget> fields) => SkGrid(cols: [for (final f in fields) SkCol(span, f)]);

  Widget _field(String label, TextEditingController ctrl, {bool number = false, int maxLines = 1}) =>
      SkField(label, SkInput(ctrl, number: number, maxLines: maxLines));

  Widget _saveButton(VoidCallback onPressed) =>
      SkButton(_saving ? 'Saving...' : 'Submit', onPressed: _saving ? null : onPressed);
}
