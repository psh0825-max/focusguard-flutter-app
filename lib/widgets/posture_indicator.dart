import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/posture.dart';

/// 자세 상태 인디케이터 (녹/노/빨)
/// 원형 게이지 + 점수 표시
/// © 2026 LightOn Plus Lab

class PostureIndicator extends StatelessWidget {
  final int score;
  final PostureStatus status;
  final double size;
  final bool showLabel;
  final bool animated;

  const PostureIndicator({
    super.key,
    required this.score,
    this.status = PostureStatus.unknown,
    this.size = 120,
    this.showLabel = true,
    this.animated = true,
  });

  Color get statusColor {
    switch (status) {
      case PostureStatus.good:
        return AppColors.postureGood;
      case PostureStatus.warning:
        return AppColors.postureWarning;
      case PostureStatus.bad:
        return AppColors.postureBad;
      case PostureStatus.unknown:
        return AppColors.textMuted;
    }
  }

  String get statusLabel {
    switch (status) {
      case PostureStatus.good:
        return '좋음';
      case PostureStatus.warning:
        return '보통';
      case PostureStatus.bad:
        return '나쁨';
      case PostureStatus.unknown:
        return '대기';
    }
  }

  String get statusEmoji {
    switch (status) {
      case PostureStatus.good:
        return '😊';
      case PostureStatus.warning:
        return '😐';
      case PostureStatus.bad:
        return '😣';
      case PostureStatus.unknown:
        return '🔍';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CircularGaugePainter(
              score: score,
              color: statusColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    statusEmoji,
                    style: TextStyle(fontSize: size * 0.2),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$score',
                    style: AppTextStyles.stat.copyWith(
                      fontSize: size * 0.25,
                      color: statusColor,
                    ),
                  ),
                  Text(
                    '점',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: size * 0.1,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusLabel,
              style: AppTextStyles.captionBold.copyWith(color: statusColor),
            ),
          ),
        ],
      ],
    );
  }
}

class _CircularGaugePainter extends CustomPainter {
  final int score;
  final Color color;

  _CircularGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 8.0;

    // 배경 원
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = AppColors.border
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.75, // 시작 각도 (-135°)
      math.pi * 1.5,     // 270° 호
      false,
      bgPaint,
    );

    // 점수 호
    if (score > 0) {
      final scorePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = color
        ..strokeCap = StrokeCap.round;

      final sweepAngle = (score / 100) * math.pi * 1.5;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * 0.75,
        sweepAngle,
        false,
        scorePaint,
      );

      // 글로우 효과
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 4
        ..color = color.withValues(alpha: 0.2)
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * 0.75,
        sweepAngle,
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.color != color;
  }
}

/// LED 상태 + 이석 감지 + 집중도 표시 위젯
class PostureExtendedInfo extends StatelessWidget {
  final String? ledColor;
  final bool isAway;
  final int? focusLevel;

  const PostureExtendedInfo({
    super.key,
    this.ledColor,
    this.isAway = false,
    this.focusLevel,
  });

  Color get _ledDisplayColor {
    switch (ledColor) {
      case 'green':
        return AppColors.postureGood;
      case 'yellow':
        return AppColors.postureWarning;
      case 'red':
        return AppColors.postureBad;
      case 'blue':
        return AppColors.blue400;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // LED 상태
        if (ledColor != null) ...[
          _InfoBadge(
            icon: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: _ledDisplayColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _ledDisplayColor.withValues(alpha: 0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            label: 'LED',
          ),
          const SizedBox(width: 12),
        ],

        // 이석 감지
        _InfoBadge(
          icon: Text(
            isAway ? '🚶' : '🪑',
            style: const TextStyle(fontSize: 14),
          ),
          label: isAway ? '이석' : '착석',
          color: isAway ? AppColors.postureWarning : AppColors.postureGood,
        ),
        const SizedBox(width: 12),

        // 집중도
        if (focusLevel != null) ...[
          _InfoBadge(
            icon: Text(
              focusLevel! >= 70
                  ? '🧠'
                  : focusLevel! >= 40
                      ? '😐'
                      : '😴',
              style: const TextStyle(fontSize: 14),
            ),
            label: '집중 $focusLevel%',
            color: focusLevel! >= 70
                ? AppColors.postureGood
                : focusLevel! >= 40
                    ? AppColors.postureWarning
                    : AppColors.postureBad,
          ),
        ],
      ],
    );
  }
}

/// 작은 정보 뱃지
class _InfoBadge extends StatelessWidget {
  final Widget icon;
  final String label;
  final Color? color;

  const _InfoBadge({
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (color ?? AppColors.textMuted).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (color ?? AppColors.textMuted).withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.overline.copyWith(
              color: color ?? AppColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// 컴팩트 자세 상태 뱃지
class PostureStatusBadge extends StatelessWidget {
  final PostureStatus status;
  final double size;

  const PostureStatusBadge({
    super.key,
    required this.status,
    this.size = 12,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case PostureStatus.good:
        color = AppColors.postureGood;
        break;
      case PostureStatus.warning:
        color = AppColors.postureWarning;
        break;
      case PostureStatus.bad:
        color = AppColors.postureBad;
        break;
      case PostureStatus.unknown:
        color = AppColors.textMuted;
        break;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}
