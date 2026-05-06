import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/session.dart';
import '../models/posture.dart';
import 'glass_card.dart';
import 'posture_indicator.dart';

/// 세션 카드 위젯
/// © 2026 LightOn Plus Lab

class SessionCard extends StatelessWidget {
  final SessionRecord session;
  final VoidCallback? onTap;

  const SessionCard({
    super.key,
    required this.session,
    this.onTap,
  });

  PostureStatus get _status {
    if (session.averagePostureScore >= 80) return PostureStatus.good;
    if (session.averagePostureScore >= 50) return PostureStatus.warning;
    return PostureStatus.bad;
  }

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat('HH:mm');
    final dateFormat = DateFormat('M/d (E)', 'ko');

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // 자세 상태 표시
          PostureStatusBadge(status: _status, size: 14),
          const SizedBox(width: 12),

          // 세션 정보
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      session.isActive ? '진행 중' : session.formattedDuration,
                      style: AppTextStyles.bodyBold,
                    ),
                    if (session.isActive) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.emerald500,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${dateFormat.format(session.startTime)} '
                  '${timeFormat.format(session.startTime)}'
                  '${session.endTime != null ? ' ~ ${timeFormat.format(session.endTime!)}' : ''}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),

          // 점수
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${session.averagePostureScore}점',
                style: AppTextStyles.statSmall.copyWith(
                  color: _getScoreColor(session.averagePostureScore),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '자세 점수',
                style: AppTextStyles.overline,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return AppColors.postureGood;
    if (score >= 50) return AppColors.postureWarning;
    return AppColors.postureBad;
  }
}

/// 활성 세션 배너
class ActiveSessionBanner extends StatelessWidget {
  final SessionRecord session;
  final VoidCallback? onStop;

  const ActiveSessionBanner({
    super.key,
    required this.session,
    this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return GradientGlassCard(
      borderGradient: AppGradients.primary,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.emerald500.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.timer_outlined,
              color: AppColors.emerald500,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.emerald500,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '세션 진행 중',
                      style: AppTextStyles.bodyBold.copyWith(
                        color: AppColors.emerald500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  session.formattedDuration,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (onStop != null)
            TextButton(
              onPressed: onStop,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.red400,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text('종료'),
            ),
        ],
      ),
    );
  }
}
