import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';

final analyticsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  final year = DateTime.now().year;
  final res = await dio.get('/analytics/overview', queryParameters: {'year': year});
  return res.data['data'];
});

class AnalyticsPage extends ConsumerWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(analyticsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: analyticsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load analytics: $e')),
        data: (data) {
          final billingMonthly = (data['billingMonthly'] as List? ?? []);
          final harvestMonthly = (data['harvestMonthly'] as List? ?? []);
          final vehicleCosts = (data['vehicleCosts'] as List? ?? []);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${data['year']} Overview', style: AppTextStyles.h3),
                const SizedBox(height: 16),

                // Revenue chart
                if (billingMonthly.isNotEmpty) ...[
                  _ChartCard(
                    title: 'Monthly Revenue (LKR)',
                    child: SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          barGroups: List.generate(12, (i) {
                            final month = billingMonthly.firstWhere(
                              (m) => m['_id'] == i + 1, orElse: () => {'revenue': 0});
                            return BarChartGroupData(x: i, barRods: [
                              BarChartRodData(
                                toY: (month['revenue'] ?? 0).toDouble(),
                                color: AppColors.billingColor,
                                width: 16,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ]);
                          }),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) => Text(
                                ['J','F','M','A','M','J','J','A','S','O','N','D'][v.toInt()],
                                style: AppTextStyles.caption,
                              ),
                            )),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Harvest line chart
                if (harvestMonthly.isNotEmpty) ...[
                  _ChartCard(
                    title: 'Harvest Income by Month',
                    child: SizedBox(
                      height: 200,
                      child: LineChart(
                        LineChartData(
                          lineBarsData: [
                            LineChartBarData(
                              spots: List.generate(12, (i) {
                                final months = harvestMonthly.where((m) => (m['_id']?['month'] ?? 0) == i + 1);
                                final income = months.fold(0.0, (s, m) => s + (m['income'] ?? 0).toDouble());
                                return FlSpot(i.toDouble(), income);
                              }),
                              isCurved: true,
                              color: AppColors.agriColor,
                              barWidth: 3,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(show: true, color: AppColors.agriColor.withOpacity(0.1)),
                            ),
                          ],
                          gridData: FlGridData(
                            show: true,
                            getDrawingHorizontalLine: (_) => FlLine(color: AppColors.border, strokeWidth: 1),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) => Text(
                                ['J','F','M','A','M','J','J','A','S','O','N','D'][v.toInt()],
                                style: AppTextStyles.caption,
                              ),
                            )),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Vehicle costs
                if (vehicleCosts.isNotEmpty) ...[
                  _ChartCard(
                    title: 'Vehicle Maintenance Cost',
                    child: Column(
                      children: vehicleCosts.map<Widget>((v) {
                        final cost = (v['totalCost'] ?? 0).toDouble();
                        final maxCost = vehicleCosts.fold(0.0, (s, x) => x['totalCost'] > s ? x['totalCost'].toDouble() : s);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(children: [
                            Expanded(flex: 2, child: Text(v['vehicle'] ?? '', style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 8),
                            Expanded(flex: 3, child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: maxCost > 0 ? cost / maxCost : 0,
                                backgroundColor: AppColors.border,
                                valueColor: const AlwaysStoppedAnimation(AppColors.vehicleColor),
                                minHeight: 8,
                              ),
                            )),
                            const SizedBox(width: 8),
                            Text(AppFormatters.compactCurrency(cost), style: AppTextStyles.caption),
                          ]),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.h4),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
