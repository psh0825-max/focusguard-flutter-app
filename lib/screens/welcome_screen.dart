import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/theme.dart';
import '../config/constants.dart';

/// 온보딩/웰컴 화면
/// 첫 실행 시 3단계 소개
/// React: WelcomeScreen.jsx 참고
/// © 2026 LightOn Plus Lab

class WelcomeScreen extends StatefulWidget {
  final String? userName;
  final VoidCallback onDone;

  const WelcomeScreen({
    super.key,
    this.userName,
    required this.onDone,
  });

  /// 첫 실행인지 체크
  static Future<bool> isFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('welcome_done') != true;
  }

  /// 온보딩 완료 저장
  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('welcome_done', true);
  }

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _step = 0;
  bool _isAnimating = true;

  static const List<_OnboardingStep> _steps = [
    _OnboardingStep(
      icon: '🛡️',
      title: '자세와 집중을\n실시간으로 분석해요',
      desc: 'AI가 자세를 감지하고\n집중도를 측정합니다',
      visual: '📊',
      gradientColors: [Color(0x3300E5A0), Color(0x337B61FF)],
    ),
    _OnboardingStep(
      icon: '📷',
      title: '카메라를\n연결하세요',
      desc: '같은 Wi-Fi에 젯슨 기기를\n연결하면 자동으로 시작됩니다',
      visual: '📡',
      gradientColors: [Color(0x336B9FFF), Color(0x3300B4D8)],
    ),
    _OnboardingStep(
      icon: '🎯',
      title: '바른 자세로\n앉아주세요',
      desc: '캘리브레이션으로\n나만의 기준을 설정합니다',
      visual: '🧍',
      gradientColors: [Color(0x337B61FF), Color(0x3300E5A0)],
    ),
  ];

  void _goToStep(int newStep) {
    if (newStep == _step) return;
    setState(() => _isAnimating = false);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _step = newStep;
          _isAnimating = true;
        });
      }
    });
  }

  void _handleNext() {
    if (_step < _steps.length - 1) {
      _goToStep(_step + 1);
    } else {
      WelcomeScreen.markDone();
      widget.onDone();
    }
  }

  void _handleSkip() {
    WelcomeScreen.markDone();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = _steps[_step];
    final isLast = _step == _steps.length - 1;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF050810), Color(0xFF0A1628), Color(0xFF0D1A2E)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 상단: 건너뛰기
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isLast)
                      TextButton(
                        onPressed: _handleSkip,
                        child: Text(
                          '건너뛰기',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // 중앙 콘텐츠
              Expanded(
                child: AnimatedOpacity(
                  opacity: _isAnimating ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSlide(
                    offset: _isAnimating ? Offset.zero : const Offset(0, 0.05),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 비주얼 아이콘
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: currentStep.gradientColors,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              currentStep.visual,
                              style: const TextStyle(fontSize: 52),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // 타이틀
                        Text(
                          currentStep.title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h1.copyWith(
                            fontSize: 28,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 설명
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            currentStep.desc,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textMuted,
                              height: 1.6,
                            ),
                          ),
                        ),

                        // 환영 메시지 (첫 스텝에서만)
                        if (_step == 0 && widget.userName != null) ...[
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.emerald500.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.emerald500.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              '${widget.userName}님, 환영합니다 👋',
                              style: TextStyle(
                                color: AppColors.emerald400,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 하단: 인디케이터 + 버튼
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  children: [
                    // 스텝 인디케이터
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_steps.length, (i) {
                        return GestureDetector(
                          onTap: () => _goToStep(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: i == _step ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: i == _step
                                  ? AppColors.emerald500
                                  : AppColors.textDisabled,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // 메인 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _handleNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLast
                              ? AppColors.emerald500
                              : AppColors.emerald500.withValues(alpha: 0.15),
                          foregroundColor:
                              isLast ? Colors.black : AppColors.emerald400,
                          elevation: isLast ? 4 : 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: isLast
                                ? BorderSide.none
                                : BorderSide(
                                    color:
                                        AppColors.emerald500.withValues(alpha: 0.3),
                                  ),
                          ),
                        ),
                        child: Text(
                          isLast ? '시작하기' : '다음',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 회사 정보
                    Text(
                      AppConstants.copyright,
                      style: TextStyle(
                        color: const Color(0xFF2A3A4C),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep {
  final String icon;
  final String title;
  final String desc;
  final String visual;
  final List<Color> gradientColors;

  const _OnboardingStep({
    required this.icon,
    required this.title,
    required this.desc,
    required this.visual,
    required this.gradientColors,
  });
}
