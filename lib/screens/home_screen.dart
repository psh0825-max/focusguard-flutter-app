import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../config/constants.dart';
import '../models/posture.dart';
import '../providers/auth_provider.dart';
import '../providers/posture_provider.dart';
import '../providers/session_provider.dart';
import '../providers/device_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/posture_indicator.dart';
import '../widgets/session_card.dart';

/// 홈 화면 (대시보드)
/// 오늘 통계, 현재 자세, 활성 세션, 최근 세션
/// © 2026 LightOn Plus Lab

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final posture = ref.watch(postureProvider);
    final session = ref.watch(sessionProvider);
    final device = ref.watch(deviceProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // 헤더
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '안녕하세요 👋',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            auth.user?.displayName ?? '사용자',
                            style: AppTextStyles.h2,
                          ),
                        ],
                      ),
                    ),
                    // Jetson 연결 상태
                    _JetsonStatusBadge(
                      isConnected: device.isConnected,
                      serverType: device.serverType,
                    ),
                  ],
                ),
              ),
            ),

            // 활성 세션 배너
            if (session.hasActiveSession)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: ActiveSessionBanner(
                    session: session.activeSession!,
                    onStop: () {
                      ref.read(sessionProvider.notifier).endSession();
                    },
                  ),
                ),
              ),

            // 현재 자세 상태
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.accessibility_new,
                              color: AppColors.emerald500, size: 20),
                          const SizedBox(width: 8),
                          Text('현재 자세', style: AppTextStyles.h3),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PostureIndicator(
                        score: posture.currentPosture?.postureScore ?? 0,
                        status: posture.currentStatus,
                        size: 140,
                      ),
                      // LED + 이석 + 집중도 확장 정보
                      if (posture.currentPosture != null) ...[
                        const SizedBox(height: 12),
                        PostureExtendedInfo(
                          ledColor: posture.currentPosture!.ledColor,
                          isAway: posture.currentPosture!.isAway,
                          focusLevel: posture.currentPosture!.focusLevel,
                        ),
                      ],
                      if (posture.currentPosture != null &&
                          posture.currentPosture!.issues.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          children: posture.currentPosture!.issues
                              .map((issue) => _IssueChip(issue: issue))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // 오늘 통계
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: _TodayStatsRow(session: session, posture: posture),
              ),
            ),

            // 빠른 시작 버튼
            if (!session.hasActiveSession)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ref.read(sessionProvider.notifier).startSession(
                          userId: auth.user?.uid ?? 'guest',
                        );
                        ref.read(postureProvider.notifier).startAnalysis();
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 24),
                      label: const Text('세션 시작'),
                    ),
                  ),
                ),
              ),

            // 최근 세션 목록
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('최근 세션', style: AppTextStyles.h3),
              ),
            ),

            if (session.todaySessions.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text('🧘', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          '오늘 아직 세션이 없어요',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '세션을 시작해서 자세를 분석해보세요!',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final s = session.todaySessions[index];
                      return SessionCard(session: s);
                    },
                    childCount: session.todaySessions.length,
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

/// 오늘 통계 행
class _TodayStatsRow extends StatelessWidget {
  final SessionState session;
  final PostureState posture;

  const _TodayStatsRow({required this.session, required this.posture});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatMiniCard(
            icon: Icons.timer_outlined,
            label: '오늘 시간',
            value: '${session.todayTotalMinutes}분',
            color: AppColors.blue400,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatMiniCard(
            icon: Icons.emoji_events_outlined,
            label: '세션',
            value: '${session.todaySessionCount}회',
            color: AppColors.amber400,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatMiniCard(
            icon: Icons.trending_up,
            label: '좋은 자세',
            value: '${posture.goodPercent}%',
            color: AppColors.emerald400,
          ),
        ),
      ],
    );
  }
}

/// 미니 통계 카드
class _StatMiniCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatMiniCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: AppTextStyles.statSmall),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.overline),
        ],
      ),
    );
  }
}

/// 이슈 칩
class _IssueChip extends StatelessWidget {
  final String issue;

  const _IssueChip({required this.issue});

  String get _label {
    switch (issue) {
      case 'turtle_neck':
        return '🐢 거북목';
      case 'shoulder_imbalance':
        return '↕️ 어깨 불균형';
      case 'spine_misalignment':
        return '🔄 척추 틀어짐';
      case 'body_rotated':
        return '↩️ 몸 회전';
      default:
        return '⚠️ $issue';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.postureBad.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.postureBad.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        _label,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.postureBad,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// Jetson 상태 뱃지
class _JetsonStatusBadge extends StatelessWidget {
  final bool isConnected;
  final String? serverType;

  const _JetsonStatusBadge({
    required this.isConnected,
    this.serverType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isConnected
            ? AppColors.emerald500.withValues(alpha: 0.15)
            : AppColors.textMuted.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isConnected
              ? AppColors.emerald500.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isConnected ? AppColors.emerald500 : AppColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isConnected
                ? 'Jetson ${serverType?.toUpperCase() ?? ''}'
                : 'Jetson 미연결',
            style: AppTextStyles.caption.copyWith(
              color: isConnected ? AppColors.emerald500 : AppColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
