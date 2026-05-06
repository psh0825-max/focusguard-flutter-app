import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../models/posture.dart';
import '../providers/posture_provider.dart';
import '../providers/session_provider.dart';
import '../providers/device_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/posture_indicator.dart';

/// 분석 화면 (카메라 — 실시간 분석)
/// © 2026 LightOn Plus Lab

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({super.key});

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  bool _isCameraInitialized = false;
  Timer? _demoTimer;

  @override
  void dispose() {
    _demoTimer?.cancel();
    super.dispose();
  }

  void _startDemoMode() {
    // 개발용: 더미 데이터로 분석 시뮬레이션
    _demoTimer?.cancel();
    _demoTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (ref.read(postureProvider).isAnalyzing) {
        final dummyData = PostureData(
          postureScore: 60 + DateTime.now().second % 40,
          neckAngle: 5 + (DateTime.now().second % 15).toDouble(),
          neckForward: 3 + (DateTime.now().second % 10).toDouble(),
          shoulderTilt: -3 + (DateTime.now().second % 6).toDouble(),
          bodyRotation: (DateTime.now().second % 8).toDouble(),
          isGoodPosture: DateTime.now().second % 3 != 0,
          issues: DateTime.now().second % 3 == 0 ? ['turtle_neck'] : [],
          severity: PostureSeverity.good,
          overallScore: 60 + DateTime.now().second % 40,
          source: 'local',
          timestamp: DateTime.now(),
        );
        ref.read(postureProvider.notifier).updatePosture(dummyData);
        ref.read(sessionProvider.notifier).recordPosture(dummyData);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final posture = ref.watch(postureProvider);
    final session = ref.watch(sessionProvider);
    final device = ref.watch(deviceProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 상단 바
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  Text('실시간 분석', style: AppTextStyles.h2),
                  const Spacer(),
                  // 분석 소스 표시
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: device.isConnected
                          ? AppColors.violet500.withValues(alpha: 0.15)
                          : AppColors.blue400.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          device.isConnected ? Icons.developer_board : Icons.phone_android,
                          size: 14,
                          color: device.isConnected ? AppColors.violet400 : AppColors.blue400,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          device.isConnected ? 'Jetson' : '로컬',
                          style: AppTextStyles.caption.copyWith(
                            color: device.isConnected ? AppColors.violet400 : AppColors.blue400,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 카메라 프리뷰
            Expanded(
              flex: 3,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.bgTertiary,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: posture.isAnalyzing
                        ? _getBorderColor(posture.currentStatus)
                        : AppColors.border,
                    width: posture.isAnalyzing ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // TODO: CameraPreview 위젯
                      // CameraPreview(controller: _cameraController)
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              posture.isAnalyzing
                                  ? Icons.videocam
                                  : Icons.videocam_off_outlined,
                              size: 64,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              posture.isAnalyzing
                                  ? '카메라 분석 중...'
                                  : '카메라를 시작하세요',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 오버레이: 자세 상태
                      if (posture.isAnalyzing && posture.currentPosture != null)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: PostureStatusBadge(
                            status: posture.currentStatus,
                            size: 16,
                          ),
                        ),

                      // 오버레이: 점수
                      if (posture.isAnalyzing && posture.currentPosture != null)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${posture.currentPosture!.postureScore}점',
                              style: AppTextStyles.bodyBold.copyWith(
                                color: _getScoreColor(posture.currentPosture!.postureScore),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // 실시간 데이터
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // 자세 상태 인디케이터
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _MetricCard(
                          label: '목 각도',
                          value: '${posture.currentPosture?.neckForward.toStringAsFixed(1) ?? '0'}°',
                          icon: Icons.person_outline,
                          isWarning: (posture.currentPosture?.neckForward ?? 0) > 10,
                        ),
                        _MetricCard(
                          label: '어깨 기울기',
                          value: '${posture.currentPosture?.shoulderTilt.toStringAsFixed(1) ?? '0'}°',
                          icon: Icons.straighten,
                          isWarning: (posture.currentPosture?.shoulderTilt.abs() ?? 0) > 5,
                        ),
                        _MetricCard(
                          label: '좋은 자세',
                          value: '${posture.goodPercent}%',
                          icon: Icons.check_circle_outline,
                          isGood: posture.goodPercent >= 70,
                        ),
                      ],
                    ),
                    const Spacer(),

                    // 세션 시작/종료 버튼
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: session.hasActiveSession
                            ? OutlinedButton.icon(
                                onPressed: () {
                                  ref.read(sessionProvider.notifier).endSession();
                                  ref.read(postureProvider.notifier).stopAnalysis();
                                  _demoTimer?.cancel();
                                },
                                icon: const Icon(Icons.stop_rounded,
                                    color: AppColors.red400),
                                label: Text(
                                  '세션 종료',
                                  style: AppTextStyles.bodyBold.copyWith(
                                    color: AppColors.red400,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.red400),
                                ),
                              )
                            : ElevatedButton.icon(
                                onPressed: () {
                                  final auth = ref.read(authProvider);
                                  ref.read(sessionProvider.notifier).startSession(
                                    userId: auth.user?.uid ?? 'guest',
                                  );
                                  ref.read(postureProvider.notifier).startAnalysis();
                                  ref.read(postureProvider.notifier).resetCounters();
                                  _startDemoMode(); // 개발용
                                },
                                icon: const Icon(Icons.play_arrow_rounded, size: 24),
                                label: const Text('세션 시작'),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getBorderColor(PostureStatus status) {
    switch (status) {
      case PostureStatus.good:
        return AppColors.postureGood;
      case PostureStatus.warning:
        return AppColors.postureWarning;
      case PostureStatus.bad:
        return AppColors.postureBad;
      case PostureStatus.unknown:
        return AppColors.border;
    }
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return AppColors.postureGood;
    if (score >= 50) return AppColors.postureWarning;
    return AppColors.postureBad;
  }
}

/// 분석 메트릭 카드
class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isWarning;
  final bool isGood;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.isWarning = false,
    this.isGood = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isWarning
        ? AppColors.postureBad
        : isGood
            ? AppColors.postureGood
            : AppColors.textSecondary;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.bodyBold.copyWith(color: color),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.overline),
        ],
      ),
    );
  }
}
