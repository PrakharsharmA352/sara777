import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';

/// "Select Market" chart directory screen backed by live markets & chart API.
class SelectMarketScreen extends StatefulWidget {
  const SelectMarketScreen({super.key});

  @override
  State<SelectMarketScreen> createState() => _SelectMarketScreenState();
}

class _SelectMarketScreenState extends State<SelectMarketScreen> {
  @override
  void initState() {
    super.initState();
    Get.find<AppSession>().fetchMarkets();
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.black87, size: 22),
                        onPressed: Get.back,
                      ),
                    ),
                    Text(
                      'select_market'.tr,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Obx(() {
                  final markets = session.markets;
                  if (session.marketsLoading.value && markets.isEmpty) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }
                  if (markets.isEmpty) {
                    return Center(
                      child: Text('no_records_yet'.tr, style: const TextStyle(color: AppColors.textMuted)),
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: session.fetchMarkets,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(74, 4, 74, 20),
                      itemCount: markets.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final m = markets[i];
                        final id = int.tryParse('${m['id'] ?? 0}') ?? 0;
                        final name = '${m['name'] ?? ''}';
                        return Material(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(4),
                            onTap: () => Get.to(() => _MarketChartScreen(marketId: id, market: name)),
                            child: Container(
                              height: 36,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarketChartScreen extends StatefulWidget {
  final int marketId;
  final String market;
  const _MarketChartScreen({required this.marketId, required this.market});

  @override
  State<_MarketChartScreen> createState() => _MarketChartScreenState();
}

class _MarketChartScreenState extends State<_MarketChartScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final data = await Get.find<AppSession>().api.get('/markets/${widget.marketId}/chart');
      if (data is List) {
        _rows = data.cast<Map<String, dynamic>>();
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            widget.market,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
        body: SafeArea(
          top: false,
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _rows.isEmpty
                  ? Center(
                      child: Text('no_records_yet'.tr, style: const TextStyle(color: AppColors.textMuted)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                      itemCount: _rows.length,
                      itemBuilder: (_, i) {
                        final r = _rows[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                            boxShadow: const [
                              BoxShadow(color: Color(0x12000000), blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${r['result_date'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  Text('${r['open_panna'] ?? '***'}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                  Text('${r['jodi'] ?? '**'}',
                                      style: const TextStyle(
                                          fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                  Text('${r['close_panna'] ?? '***'}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
