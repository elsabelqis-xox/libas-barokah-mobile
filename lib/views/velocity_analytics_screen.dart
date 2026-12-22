import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/sales_velocity_model.dart';
import '../services/app_providers.dart';
import '../services/barokah_repository.dart';
import '../widgets/product_variant_picker_sheet.dart';

class VelocityAnalyticsScreen extends StatelessWidget {
  VelocityAnalyticsScreen({super.key});

  final NumberFormat currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final BarokahRepository _repository = const BarokahRepository();

  List<({Product product, SalesVelocityModel metric})> _buildLeaderboard(
    List<Product> products,
  ) {
    final baselineByName = <String, SalesVelocityModel>{
      for (final metric in _repository.velocityMetrics)
        metric.productName.trim().toLowerCase(): metric,
    };

    final entries =
        products.map((product) {
          final baseline = baselineByName[product.name.trim().toLowerCase()];
          final categoryLabel = product.isPeciRotan ? 'Peci Rotan' : 'Sarung';
          final metric = SalesVelocityModel(
            productName: product.name,
            stockOnHand: product.totalStock,
            unitsSoldPerWeek: baseline?.unitsSoldPerWeek ?? 4,
            leadTimeDays:
                baseline?.leadTimeDays ?? (product.isPeciRotan ? 18 : 14),
            category: categoryLabel,
          );
          return (product: product, metric: metric);
        }).toList();

    entries.sort(
      (a, b) =>
          b.metric.unitsSoldPerWeek.compareTo(a.metric.unitsSoldPerWeek),
    );
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<AppState>().products;
    final leaderboard = _buildLeaderboard(products);
    final totalGross = 42600000.0;
    final totalNet = 34750000.0;
    final feeSaved = 1200000.0;

    // Pick lowest-runway active product for dynamic restock warning
    final restockCandidates =
        leaderboard.where((e) => e.metric.runwayDays.isFinite).toList()..sort(
          (a, b) => a.metric.runwayDays.compareTo(b.metric.runwayDays),
        );
    final urgentEntry =
        restockCandidates.isNotEmpty ? restockCandidates.first : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Analytics & Forecast',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF064E3B),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final sideBySide = constraints.maxWidth >= 360;
                      if (sideBySide) {
                        return Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                title: 'Total Omzet Hari Ini',
                                primaryValue: currencyFormatter.format(
                                  totalGross,
                                ),
                                secondaryValue:
                                    'Net ${currencyFormatter.format(totalNet)}',
                                accent: const Color(0xFF064E3B),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                title: 'Fee Platform Diselamatkan',
                                primaryValue: currencyFormatter.format(
                                  feeSaved,
                                ),
                                secondaryValue: 'Via Direct WA',
                                accent: const Color(0xFFD97706),
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _MetricCard(
                            title: 'Total Omzet Hari Ini',
                            primaryValue: currencyFormatter.format(totalGross),
                            secondaryValue:
                                'Net ${currencyFormatter.format(totalNet)}',
                            accent: const Color(0xFF064E3B),
                          ),
                          const SizedBox(height: 10),
                          _MetricCard(
                            title: 'Fee Platform Diselamatkan',
                            primaryValue: currencyFormatter.format(feeSaved),
                            secondaryValue: 'Via Direct WA',
                            accent: const Color(0xFFD97706),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (urgentEntry != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Color(0xFFDC2626),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'PERINGATAN RESTOCK',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            urgentEntry.metric.stockOnHand <= 0
                                ? '${urgentEntry.product.name} sudah habis (0 pcs). Segera lakukan restock.'
                                : '${urgentEntry.product.name} tersisa ${urgentEntry.metric.stockOnHand} pcs. Estimasi habis dalam ${urgentEntry.metric.runwayDays.ceil()} hari (lead time ${urgentEntry.metric.leadTimeDays} hari). Segera jadwalkan restock.',
                            style: const TextStyle(
                              color: Color(0xFF7F1D1D),
                              fontWeight: FontWeight.w600,
                              height: 1.45,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 230,
                    child: Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: Colors.green.shade100),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Komposisi Omzet',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF064E3B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 4,
                                  centerSpaceRadius: 40,
                                  sections: [
                                    PieChartSectionData(
                                      color: const Color(0xFF064E3B),
                                      value: 55,
                                      title: 'Offline',
                                      radius: 46,
                                      titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    PieChartSectionData(
                                      color: const Color(0xFFD97706),
                                      value: 25,
                                      title: 'WA',
                                      radius: 46,
                                      titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    PieChartSectionData(
                                      color: const Color(0xFF10B981),
                                      value: 20,
                                      title: 'Mkt',
                                      radius: 46,
                                      titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Sales Velocity Leaderboard',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF064E3B),
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                        ),
                      ),
                      Text(
                        '${leaderboard.length} produk induk • Live',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leaderboard.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = leaderboard[index];
                      final product = entry.product;
                      final item = entry.metric;
                      final statusColor =
                          item.status == 'Fast-Moving'
                              ? const Color(0xFF16A34A)
                              : item.status == 'Stable'
                              ? const Color(0xFFD97706)
                              : const Color(0xFFDC2626);
                      final runwayLabel =
                          item.stockOnHand <= 0
                              ? 'Runway: Habis'
                              : item.runwayDays.isFinite
                              ? 'Runway: ${item.runwayDays.ceil()} hari'
                              : 'Runway: —';

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.green.shade100),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF064E3B,
                              ).withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ProductAssetImage(
                                path: product.coverImagePath,
                                width: 54,
                                height: 54,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: Color(0xFF0F172A),
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.stockOnHand} pcs • ${item.category} • ${product.variants.length} varian',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _Pill(
                                        label:
                                            '${item.unitsSoldPerWeek.toStringAsFixed(0)} / week',
                                        bg: const Color(0xFFECFDF5),
                                        fg: const Color(0xFF065F46),
                                      ),
                                      _Pill(
                                        label: item.status,
                                        bg: statusColor.withValues(alpha: 0.12),
                                        fg: statusColor,
                                      ),
                                      _Pill(
                                        label: runwayLabel,
                                        bg:
                                            item.stockOnHand <= 0 ||
                                                    item.runwayDays <= 7
                                                ? const Color(0xFFFEF2F2)
                                                : const Color(0xFFF1F5F9),
                                        fg:
                                            item.stockOnHand <= 0 ||
                                                    item.runwayDays <= 7
                                                ? const Color(0xFFB91C1C)
                                                : const Color(0xFF334155),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Rekap laporan Excel/PDF siap diekspor (simulasi).',
                              ),
                              backgroundColor: Color(0xFF047857),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Download Laporan Excel / Rekap PDF'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF064E3B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 15,
                          horizontal: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.primaryValue,
    required this.secondaryValue,
    required this.accent,
  });

  final String title;
  final String primaryValue;
  final String secondaryValue;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.green.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              primaryValue,
              style: TextStyle(
                color: accent,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            secondaryValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
