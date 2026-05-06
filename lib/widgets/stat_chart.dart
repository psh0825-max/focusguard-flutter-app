import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/session.dart';

/// 통계 차트 위젯
/// © 2026 LightOn Plus Lab

/// 주간 자세 점수 바 차트
class WeeklyPostureChart extends StatelessWidget {
  final List<DailyStats> dailyStats; // 7일
  final double height;

  const WeeklyPostureChart({
    super.key,
    required this.dailyStats,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    final weekDays = ['월', '화', '수', '목', '금', '토', '일'];

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 100,
          minY: 0,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.bgCardElevated,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.toInt()}점',
                  AppTextStyles.captionBold.copyWith(color: Colors.white),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < weekDays.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        weekDays[index],
                        style: AppTextStyles.overline,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 25,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${value.toInt()}',
                    style: AppTextStyles.overline,
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppColors.border,
              strokeWidth: 0.5,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(7, (index) {
            final score = index < dailyStats.length
                ? dailyStats[index].averagePostureScore.toDouble()
                : 0.0;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: score,
                  color: _getBarColor(score.toInt()),
                  width: 20,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: 100,
                    color: AppColors.border.withValues(alpha: 0.3),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Color _getBarColor(int score) {
    if (score >= 80) return AppColors.postureGood;
    if (score >= 50) return AppColors.postureWarning;
    if (score > 0) return AppColors.postureBad;
    return AppColors.border;
  }
}

/// 일별 시간 추이 라인 차트
class DailyTimeChart extends StatelessWidget {
  final List<DailyStats> dailyStats;
  final double height;

  const DailyTimeChart({
    super.key,
    required this.dailyStats,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    if (dailyStats.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text('데이터가 없습니다', style: AppTextStyles.caption),
        ),
      );
    }

    final maxMinutes = dailyStats
        .fold<int>(0, (max, s) => s.totalMinutes > max ? s.totalMinutes : max)
        .toDouble();
    final yMax = (maxMinutes > 0 ? maxMinutes * 1.2 : 60).toDouble();

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: yMax,
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.bgCardElevated,
              tooltipRoundedRadius: 8,
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  return LineTooltipItem(
                    '${spot.y.toInt()}분',
                    AppTextStyles.captionBold.copyWith(
                      color: AppColors.emerald400,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < dailyStats.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${dailyStats[index].date.day}일',
                        style: AppTextStyles.overline,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 35,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${value.toInt()}분',
                    style: AppTextStyles.overline,
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppColors.border,
              strokeWidth: 0.5,
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                dailyStats.length,
                (i) => FlSpot(i.toDouble(), dailyStats[i].totalMinutes.toDouble()),
              ),
              isCurved: true,
              color: AppColors.emerald500,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: AppColors.emerald500,
                    strokeWidth: 2,
                    strokeColor: AppColors.bgPrimary,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.emerald500.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 자세 비율 파이 차트
class PostureDistributionChart extends StatelessWidget {
  final int goodPercent;
  final int warningPercent;
  final int badPercent;
  final double size;

  const PostureDistributionChart({
    super.key,
    required this.goodPercent,
    required this.warningPercent,
    required this.badPercent,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    final total = goodPercent + warningPercent + badPercent;
    if (total == 0) {
      return SizedBox(
        width: size,
        height: size,
        child: const Center(
          child: Text('데이터 없음', style: AppTextStyles.caption),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: size * 0.3,
          sectionsSpace: 2,
          sections: [
            if (goodPercent > 0)
              PieChartSectionData(
                value: goodPercent.toDouble(),
                color: AppColors.postureGood,
                title: '$goodPercent%',
                titleStyle: AppTextStyles.captionBold.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
                radius: size * 0.2,
              ),
            if (warningPercent > 0)
              PieChartSectionData(
                value: warningPercent.toDouble(),
                color: AppColors.postureWarning,
                title: '$warningPercent%',
                titleStyle: AppTextStyles.captionBold.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
                radius: size * 0.2,
              ),
            if (badPercent > 0)
              PieChartSectionData(
                value: badPercent.toDouble(),
                color: AppColors.postureBad,
                title: '$badPercent%',
                titleStyle: AppTextStyles.captionBold.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
                radius: size * 0.2,
              ),
          ],
        ),
      ),
    );
  }
}
