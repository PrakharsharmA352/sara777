import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/image_viewer.dart';
import '../widgets/rich_editor.dart';
import '../widgets/skote_kit.dart';

/// The Settings menu: Main, Contact, How To Play, Slider Images and Withdraw Day Option.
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

  // Numbers and one-line texts of the "main" group, by their key in it.
  final Map<String, TextEditingController> _main = {
    for (final k in [..._payKeys, ..._limits.keys, 'share_link', 'upi_id', 'manual_upi', 'marquee_text'])
      k: TextEditingController(),
  };
  static const _payKeys = ['phonepe_number', 'gpay_number', 'paytm_number'];
  static const _limits = {
    'min_deposit': 'Minimum Deposite',
    'max_deposit': 'Maximum Deposite',
    'min_withdraw': 'Minimum Withdrawal',
    'max_withdraw': 'Maximum Withdrawal',
    'min_transfer': 'Minimum Transfer',
    'max_transfer': 'Maximum Transfer',
    'min_bid': 'Minimum Bid Amount',
    'max_bid': 'Maximum Bid Amount',
    'welcome_bonus': 'Welcome Bonus',
  };
  static const _defaults = {'min_deposit': 100, 'min_withdraw': 1000};
  String _openTime = '', _closeTime = '';

  // Contact settings
  final Map<String, TextEditingController> _contact = {
    for (final k in ['whatsapp_home', 'call_number', 'telegram_url']) k: TextEditingController(),
  };
  final _gatewayKey = TextEditingController();
  final _withdrawMoney = RichEditorController();
  final _addMoney = RichEditorController();

  // How to play
  final _youtubeId = TextEditingController();
  final _howToPlay = RichEditorController();

  // Slider images
  final _slideOrder = TextEditingController();
  List<Map<String, dynamic>> _sliders = [];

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
    for (final c in [..._main.values, ..._contact.values, _gatewayKey, _youtubeId, _slideOrder]) {
      c.dispose();
    }
    super.dispose();
  }

  /// One stored settings group. PHP sends an empty one as a list, hence the type check.
  Map<String, dynamic> _group(String key) {
    final value = _all[key];
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      if (_mode == 'sliders') {
        final rows = await AdminApi.instance.get('/admin/sliders');
        _sliders = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
        return;
      }
      final res = await AdminApi.instance.get('/admin/settings');
      _all = res is Map<String, dynamic> ? res : {};

      final main = _group('main');
      for (final f in _main.entries) {
        f.value.text = '${main[f.key] ?? _defaults[f.key] ?? ''}';
      }
      _openTime = _to24(main['withdraw_open_time']);
      _closeTime = _to24(main['withdraw_close_time']);
      // Older saves hold only the app's one-line version, with items separated by wide gaps.
      _withdrawMoney.load(
        html: main['withdraw_html'] as String?,
        lines: '${main['withdraw_marquee'] ?? ''}'.split(RegExp(r'\s{3,}|\n')),
      );
      _addMoney.load(html: main['add_money_html'] as String?, lines: const []);

      final contact = _group('contact');
      for (final f in _contact.entries) {
        f.value.text = '${contact[f.key] ?? ''}';
      }
      _gatewayKey.text = '${_group('gateway')['paypayment_key'] ?? ''}';

      final how = _group('how_to_play');
      _youtubeId.text = _videoId('${how['youtube_url'] ?? ''}') ?? '';
      _howToPlay.load(
        html: how['html'] as String?,
        lines: ((how['steps'] as List?) ?? []).map((e) => '$e'),
      );

      final days = _group('withdraw_days');
      final closed = days.isEmpty ? (main['withdraw_closed_days'] as List?) ?? const [] : const [];
      for (final d in _weekDays) {
        _daysEnabled[d] = days[d] != false && days[d] != 0 && !closed.contains(d);
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// "04:00 PM" as "16:00:00"; empty when unset or unreadable.
  static String _to24(Object? value) {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})(?::\d{2})?\s*([AaPp])?').firstMatch('${value ?? ''}');
    if (m == null) return '';
    var hour = int.parse(m[1]!);
    if (m[3] != null) hour = hour % 12 + (m[3]!.toLowerCase() == 'p' ? 12 : 0);
    return '${'$hour'.padLeft(2, '0')}:${m[2]}:00';
  }

  static String _to12(String value) => value.isEmpty ? '' : fmtTime('2000-01-01 $value').replaceAll('\u00A0', ' ');

  /// The id in a YouTube link, or the text itself when it already is one.
  static String? _videoId(String text) =>
      RegExp(r'(?:youtu\.be/|[?&]v=|/embed/|/shorts/|/live/)([\w-]{11})(?![\w-])').firstMatch(text)?[1] ??
      RegExp(r'^[\w-]{11}$').firstMatch(text.trim())?[0];

  /// Saves each setting group in turn, then reloads.
  Future<void> _save(Map<String, Map<String, dynamic>> groups) async {
    setState(() => _saving = true);
    try {
      for (final g in groups.entries) {
        await AdminApi.instance.put('/admin/settings', {'setting_key': g.key, 'value': g.value});
      }
      _toast('${widget.title} saved successfully');
      await _load();
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// The stored group with [changes] applied, so keys this screen does not show are kept.
  Map<String, dynamic> _merged(String key, Map<String, dynamic> changes) => {..._group(key), ...changes};

  /// Parsed values of [fields] (key: label), or null after telling the user which one is wrong.
  /// Empty counts as 0, which means "no limit".
  Map<String, int>? _numbers(Map<String, String> fields) {
    final out = <String, int>{};
    for (final f in fields.entries) {
      final text = _main[f.key]!.text.trim();
      final value = text.isEmpty ? 0 : num.tryParse(text)?.toInt();
      if (value == null || value < 0) {
        _toast('Enter a valid number for ${f.value}');
        return null;
      }
      out[f.key] = value;
    }
    for (final k in ['deposit', 'withdraw', 'transfer', 'bid']) {
      final max = out['max_$k'] ?? 0;
      if (max > 0 && max < (out['min_$k'] ?? 0)) {
        _toast('${fields['max_$k']} must not be less than ${fields['min_$k']}');
        return null;
      }
    }
    return out;
  }

  Map<String, dynamic> _texts(Map<String, TextEditingController> from, Iterable<String> keys) =>
      {for (final k in keys) k: from[k]!.text.trim()};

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
    Widget pay(String key, String label, String hint) =>
        Padding(padding: const EdgeInsets.only(bottom: 16), child: _field(label, _main[key]!, hint: hint));
    Widget time(String label, String value, ValueChanged<String> onChanged) => SkField.form(
          label,
          SkTime(value: value, onChanged: (v) => setState(() => onChanged(v))),
          labelWidth: 134,
        );
    return SkFormCard(sections: [
      [
        pay('phonepe_number', 'PHONEPE NUMBER', 'Enter PHONEPE NUMBER'),
        pay('gpay_number', 'GOOGLE PAY NUMBER', 'Enter GOOGLE PAY Number'),
        pay('paytm_number', 'PAYTM NUMBER', 'Enter PAYTM NUMBER'),
        _saveButton(() => _save({'main': _merged('main', _texts(_main, _payKeys))})),
      ],
      [
        SkGrid(
          align: WrapCrossAlignment.start,
          cols: [
            for (final f in _limits.entries) SkCol(4, _field(f.value, _main[f.key]!, number: true, hint: '0')),
            SkCol(3, time('Withdraw Open Time', _openTime, (v) => _openTime = v)),
            SkCol(3, time('Withdraw Close Time', _closeTime, (v) => _closeTime = v)),
            SkCol(6, _field('Website & Share Button Link', _main['share_link']!, hint: 'Enter Website Link')),
          ],
        ),
        const SizedBox(height: 15.5),
        _saveButton(() {
          final numbers = _numbers(_limits);
          if (numbers == null) return;
          _save({
            'main': _merged('main', {
              ...numbers,
              'withdraw_open_time': _to12(_openTime),
              'withdraw_close_time': _to12(_closeTime),
              ..._texts(_main, ['share_link']),
            }),
          });
        }),
      ],
    ]);
  }

  Widget _buildContactForm() {
    return SkFormCard(sections: [
      [
        SkGrid(
          align: WrapCrossAlignment.start,
          cols: [
            SkCol(4, _field('Mobile Number', _contact['call_number']!, bold: true, hint: 'Enter Mobile Number')),
            SkCol(4, _field('WhatsApp Number', _contact['whatsapp_home']!, bold: true, hint: 'Enter WhatsApp Number')),
            SkCol(4, _field('Telegram', _contact['telegram_url']!, bold: true, hint: 'Enter Telegram Link')),
            SkCol(6, _field('UPI Id', _main['upi_id']!, bold: true, hint: 'Enter UPI Id')),
            SkCol(6, _field('Dashboard', _main['marquee_text']!, bold: true, hint: 'Enter Dashboard Text')),
            SkCol(
              6,
              _field('Manual UPI ( IF You FIll This Manual Deposit Start Automatically)', _main['manual_upi']!,
                  bold: true, hint: 'Enter Manual UPI'),
            ),
            SkCol(
              6,
              _field('Payment Gateway (Paypayment.site)', _gatewayKey, bold: true, hint: 'Enter Gateway Key'),
            ),
            SkCol(6, SkField.form('Withdraw Money (Optional)', RichEditor(_withdrawMoney), bold: true)),
            SkCol(6, SkField.form('Add Money', RichEditor(_addMoney), bold: true)),
          ],
        ),
        const SizedBox(height: 15.5),
        _saveButton(() => _save({
              'contact': _merged('contact', _texts(_contact, ['whatsapp_home', 'call_number', 'telegram_url'])),
              'main': _merged('main', {
                ..._texts(_main, ['upi_id', 'marquee_text', 'manual_upi']),
                'withdraw_html': _withdrawMoney.html,
                // The app scrolls this as a single line.
                'withdraw_marquee': _lines(_withdrawMoney).join('   '),
                'add_money_html': _addMoney.html,
                'add_money_text': _lines(_addMoney).join('\n'),
              }),
              'gateway': _merged('gateway', {'paypayment_key': _gatewayKey.text.trim()}),
            })),
      ],
    ]);
  }

  static List<String> _lines(RichEditorController c) =>
      (c.text ?? '').split('\n').where((l) => l.trim().isNotEmpty).toList();

  Widget _buildHowToPlayForm() {
    return SkFormCard(bottom: 20, sections: [
      [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkField.form('How to Play Content', RichEditor(_howToPlay), bold: true),
              const SizedBox(height: 16),
              SkGrid(cols: [
                SkCol(
                  4,
                  SkField.form(
                    'Youtube Video ID ( How To Play )',
                    SkInput(_youtubeId, hint: 'Enter only youtube video ID'),
                    bold: true,
                    labelWidth: 180,
                  ),
                ),
              ]),
              const SizedBox(height: 15.5),
              _saveButton(() {
                final typed = _youtubeId.text.trim();
                final id = _videoId(typed);
                if (typed.isNotEmpty && id == null) {
                  _toast('Enter a valid youtube video ID');
                  return;
                }
                // Without a video the app's button keeps opening the saved channel, if there is one.
                final saved = '${_group('how_to_play')['youtube_url'] ?? ''}';
                final channel = saved.isEmpty || _videoId(saved) != null ? 'https://www.youtube.com' : saved;
                _save({
                  'how_to_play': _merged('how_to_play', {
                    'html': _howToPlay.html,
                    // One line per step, which is how the app lists them.
                    'steps': _lines(_howToPlay),
                    'youtube_url': id == null ? channel : 'https://www.youtube.com/watch?v=$id',
                  }),
                });
              }),
            ],
          ),
        ),
      ],
    ]);
  }

  Widget _buildSlidersForm() {
    Widget action(String label, Color color, VoidCallback onTap) =>
        SkButton(label, size: SkSize.tiny, outline: true, color: color, onPressed: _saving ? null : onTap);
    return SkCard(
      title: 'Game Name List',
      trailing: SkButton('Add Slider Image', size: SkSize.small, onPressed: _saving ? null : _openSliderDrawer),
      titleGap: 7.5,
      bottom: 36,
      child: SkTable(
        headers: const ['#', 'Slider Image', 'Display Order', 'Creation Date', 'Status', 'Action'],
        rows: [
          for (final (i, s) in _sliders.indexed)
            [
              '${i + 1}',
              _thumbnail(AdminApi.fileUrl('${s['image']}')),
              '${s['display_order']}',
              '${s['created_at']}'.split(' ').first,
              SkBadge(s['is_active'] == true ? 'Active' : 'Inactive', AppColors.danger),
              Row(mainAxisSize: MainAxisSize.min, children: [
                s['is_active'] == true
                    ? action('Inactivate', AppColors.danger, () => _toggleSlider(s))
                    : action('Active', AppColors.success, () => _toggleSlider(s)),
                const SizedBox(width: 4),
                action('Delete', AppColors.danger, () => _deleteSlider(s)),
              ]),
            ],
        ],
      ),
    );
  }

  Widget _thumbnail(String url) => Tooltip(
        message: 'View image',
        child: InkWell(
          onTap: () => showImageViewer(context, url),
          child: Stack(clipBehavior: Clip.none, children: [
            // The reference shows the images as a bulleted list hanging into the cell's margin.
            const Positioned(
              left: -13,
              top: 7,
              child: CircleAvatar(radius: 2.2, backgroundColor: AppColors.textDark),
            ),
            SizedBox(
              width: 50,
              height: 18.5,
              child: Image.network(
                url,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image_outlined, size: 18, color: AppColors.textMuted),
              ),
            ),
          ]),
        ),
      );

  Future<void> _openSliderDrawer() {
    _slideOrder.clear();
    PickedImage? file;
    return showSkDrawer(
      context,
      title: 'Add Slider Image',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDrawer) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkField(
              'Slider Image',
              SkFile(
                name: file?.name,
                onTap: () async {
                  try {
                    final picked = await pickImage();
                    if (picked != null && ctx.mounted) setDrawer(() => file = picked);
                  } catch (e) {
                    _toast('$e'.replaceFirst('Error: ', ''));
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            SkField('Display Order', SkInput(_slideOrder, number: true, hint: 'Enter Image Display Order')),
            const SizedBox(height: 16),
            Row(children: [
              SkButton('Submit', onPressed: () {
                final image = file;
                final order = _slideOrder.text.trim();
                if (image == null) {
                  _toast('Choose a slider image');
                } else if (order.isNotEmpty && int.tryParse(order) == null) {
                  _toast('Enter a valid display order');
                } else {
                  Navigator.of(ctx).pop();
                  _changeSliders(
                    'Slider image added',
                    () => AdminApi.instance.upload(
                      '/admin/sliders',
                      field: 'image',
                      filename: image.name,
                      bytes: image.bytes,
                      fields: {'display_order': order},
                    ),
                  );
                }
              }),
              const SizedBox(width: 8),
              SkButton('Reset', color: AppColors.danger, onPressed: () {
                _slideOrder.clear();
                setDrawer(() => file = null);
              }),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _changeSliders(String done, Future<dynamic> Function() request) async {
    setState(() => _saving = true);
    try {
      await request();
      _toast(done);
      await _load();
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleSlider(Map<String, dynamic> s) =>
      _changeSliders('Slider image updated', () => AdminApi.instance.patch('/admin/sliders/${s['id']}/toggle'));

  Future<void> _deleteSlider(Map<String, dynamic> s) async {
    final ok = await skConfirm(
      context,
      title: 'Delete Slider Image',
      message: 'Are you sure you want to delete this slider image?',
      color: AppColors.danger,
    );
    if (ok) await _changeSliders('Slider image deleted', () => AdminApi.instance.delete('/admin/sliders/${s['id']}'));
  }

  Widget _buildWithdrawDaysForm() {
    return SkFormCard(sections: [
      [
        for (final d in _weekDays)
          Padding(
            padding: const EdgeInsets.only(bottom: 32),
            child: SkGrid(cols: [
              SkCol(
                4,
                SkField.form(
                  d,
                  SkSelect<bool>(
                    value: _daysEnabled[d] ?? true,
                    items: const [(true, 'Active'), (false, 'Inactive')],
                    onChanged: (v) => setState(() => _daysEnabled[d] = v ?? false),
                  ),
                  bold: true,
                ),
              ),
            ]),
          ),
        _saveButton(() => _save({'withdraw_days': Map<String, dynamic>.from(_daysEnabled)})),
      ],
    ]);
  }

  Widget _field(String label, TextEditingController ctrl, {bool number = false, bool bold = false, String? hint}) =>
      SkField.form(label, SkInput(ctrl, number: number, hint: hint), bold: bold);

  Widget _saveButton(VoidCallback onPressed) =>
      SkButton(_saving ? 'Saving...' : 'Submit', onPressed: _saving ? null : onPressed);
}
