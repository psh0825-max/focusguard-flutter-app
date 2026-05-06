import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../services/ai_coach_service.dart';
import '../widgets/glass_card.dart';

/// AI 코치 화면
/// 실시간 코칭 메시지 목록 + 리포트 요청
/// React: AICoachPanel.jsx 참고
/// © 2026 LightOn Plus Lab

class AICoachScreen extends StatefulWidget {
  final AICoachService aiCoach;

  const AICoachScreen({super.key, required this.aiCoach});

  @override
  State<AICoachScreen> createState() => _AICoachScreenState();
}

class _AICoachScreenState extends State<AICoachScreen> {
  bool _reportLoading = false;
  String? _reportType;

  // 트리거별 스타일
  static const Map<String, _TriggerStyle> _triggerStyles = {
    'posture_danger': _TriggerStyle('🔴', Color(0xFFFF4757), '자세 경고'),
    'focus_drop': _TriggerStyle('🟡', Color(0xFFFFA502), '집중도 저하'),
    'session_end': _TriggerStyle('✅', Color(0xFF2ED573), '세션 완료'),
    'daily_report': _TriggerStyle('📊', Color(0xFF1E90FF), '일일 리포트'),
    'weekly_report': _TriggerStyle('📈', Color(0xFF9B59B6), '주간 리포트'),
  };

  static const _defaultStyle = _TriggerStyle('🤖', Color(0xFF748CAB), 'AI 코치');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      appBar: AppBar(
        title: const Text('🤖 AI 코치'),
        backgroundColor: AppColors.bgPrimary,
        actions: [
          if (widget.aiCoach.messages.isNotEmpty)
            TextButton(
              onPressed: () {
                widget.aiCoach.clearMessages();
                setState(() {});
              },
              child: Text(
                '모두 지우기',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 리포트 요청 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: _ReportButton(
                    label: '📊 일일 리포트',
                    isLoading: _reportLoading && _reportType == 'daily',
                    onTap: () => _requestReport('daily'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ReportButton(
                    label: '📈 주간 리포트',
                    isLoading: _reportLoading && _reportType == 'weekly',
                    onTap: () => _requestReport('weekly'),
                  ),
                ),
              ],
            ),
          ),

          // 메시지 목록
          Expanded(
            child: StreamBuilder<List<CoachMessage>>(
              stream: widget.aiCoach.messageStream,
              initialData: widget.aiCoach.messages,
              builder: (context, snapshot) {
                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🤖', style: TextStyle(fontSize: 64)),
                        const SizedBox(height: 16),
                        Text(
                          'AI 코칭 메시지가 없습니다',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '자세/집중 이벤트 발생 시\n자동으로 코칭합니다',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final style =
                        _triggerStyles[msg.trigger] ?? _defaultStyle;
                    return _CoachMessageCard(
                      message: msg,
                      style: style,
                      onDismiss: () {
                        widget.aiCoach.dismissMessage(msg.id);
                        setState(() {});
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _requestReport(String type) async {
    setState(() {
      _reportLoading = true;
      _reportType = type;
    });

    // TODO: 실제 세션 데이터로 리포트 요청
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _reportLoading = false;
      _reportType = null;
    });
  }
}

class _TriggerStyle {
  final String icon;
  final Color color;
  final String label;

  const _TriggerStyle(this.icon, this.color, this.label);
}

/// 코칭 메시지 카드
class _CoachMessageCard extends StatelessWidget {
  final CoachMessage message;
  final _TriggerStyle style;
  final VoidCallback onDismiss;

  const _CoachMessageCard({
    required this.message,
    required this.style,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final time =
        '${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        borderColor: style.color.withValues(alpha: 0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더
            Row(
              children: [
                Text(style.icon, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  style.label,
                  style: TextStyle(
                    color: style.color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  time,
                  style: TextStyle(
                    color: AppColors.textDisabled,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onDismiss,
                  child: Icon(
                    Icons.close,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // 메시지 본문
            Text(
              message.message,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 리포트 요청 버튼
class _ReportButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onTap;

  const _ReportButton({
    required this.label,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isLoading
              ? const Color(0xFF1E90FF).withValues(alpha: 0.2)
              : const Color(0xFF1E90FF).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF1E90FF).withValues(alpha: 0.2),
          ),
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation(Color(0xFF1E90FF)),
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF1E90FF),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
