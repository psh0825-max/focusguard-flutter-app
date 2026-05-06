import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../models/session.dart';
import '../providers/session_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/stat_chart.dart';

/// 통계 화면 (차트)
/// 일별/주별 통계, 자세 분포
/// © 2026 LightOn Plus Lab

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);

    // 임시 데이터 (개발용)
    final weekStats = List.generate(7, (i) {
      return DailyStats(
        date: DateTime.now().subtract(Duration(days: 6 - i)),
        totalMinutes: [45, 30, 60, 20, 50, 40, 35][i],
        sessionCount: [3, 2, 4, 1, 3, 2, 2][i],
        averagePostureScore: [78, 65, 82, 55, 75, 88, 70][i],
        averageFocusScore: [80, 70, 85, 60, 78, 90, 72][i],
        goodPosturePercent: [70, 55, 80, 40, 65, 85, 60][i],
      );
    });

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // 헤더
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('통계', style: AppTextStyles.h1),
              ),
            ),

            // 탭 바
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bgTertiary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    onTap: (_) => setState(() {}),
                    indicator: BoxDecoration(
                      color: AppColors.emerald500,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textMuted,
                    dividerColor: Colors.transparent,
                    labelStyle: AppTextStyles.captionBold,
                    tabs: const [
                      Tab(text: '주간'),
                      Tab(text: '월간'),
                    ],
                  ),
                ),
              ),
            ),

            // 요약 통계
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: '총 시간',
                        value: '${session.weekTotalMinutes}분',
                        icon: Icons.timer_outlined,
                        color: AppColors.blue400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: '평균 자세',
                        value: '${session.todayAveragePosture}점',
                        icon: Icons.trending_up,
                        color: AppColors.emerald400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: '세션 수',
                        value: '${session.todaySessionCount}회',
                        icon: Icons.calendar_today,
                        color: AppColors.amber400,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 자세 점수 차트
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.bar_chart,
                              color: AppColors.emerald500, size: 20),
                          const SizedBox(width: 8),
                          Text('자세 점수 추이', style: AppTextStyles.h3),
                        ],
                      ),
                      const SizedBox(height: 16),
                      WeeklyPostureChart(dailyStats: weekStats),
                    ],
                  ),
                ),
              ),
            ),

            // 시간 추이 차트
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.show_chart,
                              color: AppColors.blue400, size: 20),
                          const SizedBox(width: 8),
                          Text('학습 시간 추이', style: AppTextStyles.h3),
                        ],
                      ),
                      const SizedBox(height: 16),
                      DailyTimeChart(dailyStats: weekStats),
                    ],
                  ),
                ),
              ),
            ),

            // 자세 분포
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.pie_chart_outline,
                              color: AppColors.violet400, size: 20),
                          const SizedBox(width: 8),
                          Text('자세 분포', style: AppTextStyles.h3),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const PostureDistributionChart(
                            goodPercent: 65,
                            warningPercent: 25,
                            badPercent: 10,
                            size: 120,
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _LegendItem(
                                  color: AppColors.postureGood,
                                  label: '좋음',
                                  percent: 65,
                                ),
                                const SizedBox(height: 8),
                                _LegendItem(
                                  color: AppColors.postureWarning,
                                  label: '보통',
                                  percent: 25,
                                ),
                                const SizedBox(height: 8),
                                _LegendItem(
                                  color: AppColors.postureBad,
                                  label: '나쁨',
                                  percent: 10,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // AI 인사이트 (향후 구현)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🤖', style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Text('AI 코치 인사이트', style: AppTextStyles.h3),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InsightCard(
                        emoji: '💪',
                        title: '꾸준한 연습!',
                        desc: '이번 주 평균 자세 점수가 지난주보다 5점 올랐어요.',
                        color: AppColors.emerald500,
                      ),
                      const SizedBox(height: 8),
                      _InsightCard(
                        emoji: '⚠️',
                        title: '거북목 주의',
                        desc: '오후 3시-5시에 목이 많이 나가요. 스트레칭을 해보세요.',
                        color: AppColors.amber500,
                      ),
                      const SizedBox(height: 8),
                      _InsightCard(
                        emoji: '💡',
                        title: '25분 집중법',
                        desc: '25분 집중 후 5분 휴식하면 자세 유지에 도움이 됩니다.',
                        color: AppColors.blue500,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 하단 여백
            const SliverToBoxAdapter(
              child: SizedBox(height: 100),
            ),
          ],
        ),
      ),
    );
  }
}

/// 요약 카드
class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(value, style: AppTextStyles.statSmall),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.overline),
        ],
      ),
    );
  }
}

/// 범례 아이템
class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int percent;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.caption),
        const Spacer(),
        Text(
          '$percent%',
          style: AppTextStyles.captionBold.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

/// AI 인사이트 카드
class _InsightCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String desc;
  final Color color;

  const _InsightCard({
    required this.emoji,
    required this.title,
    required this.desc,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyBold.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
