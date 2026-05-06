import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/device_provider.dart';
import '../widgets/glass_card.dart';

/// 설정 화면
/// 프로필, 디바이스, 알림, 자세 민감도, 테마, 사업자정보, 로그아웃
/// © 2026 LightOn Plus Lab

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // 알림 설정
  bool _vibrationEnabled = true;
  bool _soundEnabled = true;

  // 자세 민감도 (1~5, 기본 3)
  double _postureSensitivity = 3.0;

  // 다크모드
  bool _isDarkMode = true;

  // Jetson 수동 연결용
  final _ipController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final deviceState = ref.watch(deviceProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── 헤더 ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Text('설정', style: AppTextStyles.h1),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 12),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 1. 프로필 섹션
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('프로필'),
                  const SizedBox(height: 8),
                  GlassCard(
                    child: Row(
                      children: [
                        // 아바타
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppGradients.primary,
                          ),
                          child: Center(
                            child: Text(
                              user?.displayName.isNotEmpty == true
                                  ? user!.displayName[0]
                                  : '?',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? '사용자',
                                style: AppTextStyles.bodyBold,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '이메일 미설정',
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    user?.rankEmoji ?? '🥉',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    user?.rankLevel ?? '브론즈',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.emerald400,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 2. Jetson 디바이스 관리
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('Jetson 디바이스'),
                  const SizedBox(height: 8),
                  GlassCard(
                    child: Column(
                      children: [
                        // 연결 상태
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: deviceState.isConnected
                                    ? AppColors.emerald500.withOpacity(0.15)
                                    : AppColors.bgTertiary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                deviceState.isConnected
                                    ? Icons.developer_board
                                    : Icons.developer_board_off_outlined,
                                color: deviceState.isConnected
                                    ? AppColors.emerald400
                                    : AppColors.textMuted,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    deviceState.isConnected
                                        ? 'Jetson 연결됨'
                                        : '연결 안 됨',
                                    style: AppTextStyles.bodyBold,
                                  ),
                                  if (deviceState.statusMessage != null)
                                    Text(
                                      deviceState.statusMessage!,
                                      style: AppTextStyles.caption,
                                    ),
                                  if (deviceState.serverUrl != null)
                                    Text(
                                      deviceState.serverUrl!,
                                      style: AppTextStyles.overline,
                                    ),
                                ],
                              ),
                            ),
                            // 연결/해제 버튼
                            _buildSmallButton(
                              label: deviceState.isConnected ? '해제' : '연결',
                              color: deviceState.isConnected
                                  ? AppColors.red400
                                  : AppColors.emerald500,
                              isLoading: deviceState.isConnecting,
                              onTap: () {
                                if (deviceState.isConnected) {
                                  ref.read(deviceProvider.notifier).disconnect();
                                } else {
                                  _showConnectDialog(context);
                                }
                              },
                            ),
                          ],
                        ),
                        if (deviceState.errorMessage != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.red500.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppColors.red400, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    deviceState.errorMessage!,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.red400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 3. 알림 설정
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('알림'),
                  const SizedBox(height: 8),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                    child: Column(
                      children: [
                        _buildToggleRow(
                          icon: Icons.vibration,
                          label: '진동 알림',
                          subtitle: '나쁜 자세 감지 시 진동',
                          value: _vibrationEnabled,
                          onChanged: (v) => setState(() => _vibrationEnabled = v),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildToggleRow(
                          icon: Icons.volume_up_outlined,
                          label: '소리 알림',
                          subtitle: '나쁜 자세 감지 시 효과음',
                          value: _soundEnabled,
                          onChanged: (v) => setState(() => _soundEnabled = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 4. 자세 민감도
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('자세 민감도'),
                  const SizedBox(height: 8),
                  GlassCard(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('민감도', style: AppTextStyles.body),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: _sensitivityColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _sensitivityLabel,
                                style: AppTextStyles.captionBold.copyWith(
                                  color: _sensitivityColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: _sensitivityColor,
                            inactiveTrackColor: AppColors.bgTertiary,
                            thumbColor: _sensitivityColor,
                            overlayColor: _sensitivityColor.withOpacity(0.15),
                            trackHeight: 6,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 10),
                          ),
                          child: Slider(
                            value: _postureSensitivity,
                            min: 1,
                            max: 5,
                            divisions: 4,
                            onChanged: (v) =>
                                setState(() => _postureSensitivity = v),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('낮음', style: AppTextStyles.overline),
                            Text('높음', style: AppTextStyles.overline),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _sensitivityDescription,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 5. 테마
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('화면'),
                  const SizedBox(height: 8),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                    child: _buildToggleRow(
                      icon: Icons.dark_mode_outlined,
                      label: '다크 모드',
                      subtitle: '어두운 테마 사용',
                      value: _isDarkMode,
                      onChanged: (v) => setState(() => _isDarkMode = v),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 6. 약관 & 정보
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  _buildSectionTitle('약관 및 정보'),
                  const SizedBox(height: 8),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
                    child: Column(
                      children: [
                        _buildNavRow(
                          icon: Icons.description_outlined,
                          label: '이용약관',
                          onTap: () {
                            // TODO: 이용약관 웹뷰 또는 URL 열기
                          },
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildNavRow(
                          icon: Icons.privacy_tip_outlined,
                          label: '개인정보처리방침',
                          onTap: () {
                            // TODO: 개인정보처리방침 웹뷰 또는 URL 열기
                          },
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildNavRow(
                          icon: Icons.business_outlined,
                          label: '사업자정보',
                          onTap: () => _showBusinessInfoSheet(context),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 7. 로그아웃
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showLogoutDialog(context),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('로그아웃'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red400,
                        side: const BorderSide(color: AppColors.red400),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  // 8. 푸터
                  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
                  Center(
                    child: Column(
                      children: [
                        Text(
                          AppConstants.appName,
                          style: AppTextStyles.captionBold.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'v${AppConstants.appVersion}',
                          style: AppTextStyles.overline,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppConstants.copyright,
                          style: AppTextStyles.overline.copyWith(
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────
  // 위젯 빌더
  // ──────────────────────────────────────────

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.overline.copyWith(
        fontSize: 12,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _buildToggleRow({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.body),
                Text(subtitle, style: AppTextStyles.overline),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.emerald500,
            inactiveTrackColor: AppColors.bgTertiary,
          ),
        ],
      ),
    );
  }

  Widget _buildNavRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: AppTextStyles.body),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  // ──────────────────────────────────────────
  // 민감도 헬퍼
  // ──────────────────────────────────────────

  String get _sensitivityLabel {
    switch (_postureSensitivity.round()) {
      case 1:
        return '매우 낮음';
      case 2:
        return '낮음';
      case 3:
        return '보통';
      case 4:
        return '높음';
      case 5:
        return '매우 높음';
      default:
        return '보통';
    }
  }

  Color get _sensitivityColor {
    switch (_postureSensitivity.round()) {
      case 1:
      case 2:
        return AppColors.blue400;
      case 3:
        return AppColors.emerald400;
      case 4:
      case 5:
        return AppColors.amber400;
      default:
        return AppColors.emerald400;
    }
  }

  String get _sensitivityDescription {
    switch (_postureSensitivity.round()) {
      case 1:
        return '큰 자세 변화만 감지합니다. 자유로운 움직임을 원할 때 적합합니다.';
      case 2:
        return '약간의 여유를 두고 자세를 감지합니다.';
      case 3:
        return '일반적인 사무 환경에 적합한 기본 민감도입니다.';
      case 4:
        return '작은 자세 변화도 감지합니다. 집중 학습 시 추천합니다.';
      case 5:
        return '미세한 자세 변화도 감지합니다. 교정 초기 단계에 추천합니다.';
      default:
        return '';
    }
  }

  // ──────────────────────────────────────────
  // 다이얼로그
  // ──────────────────────────────────────────

  void _showConnectDialog(BuildContext context) {
    _ipController.clear();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Jetson 연결', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Text(
              '같은 네트워크의 Jetson IP를 입력하거나 자동 검색하세요.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _ipController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: '192.168.x.x',
                prefixIcon: Icon(Icons.router_outlined),
                labelText: 'Jetson IP 주소',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ref.read(deviceProvider.notifier).autoDiscover();
                    },
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('자동 검색'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final ip = _ipController.text.trim();
                      if (ip.isNotEmpty) {
                        Navigator.pop(ctx);
                        ref.read(deviceProvider.notifier).connect(ip);
                      }
                    },
                    icon: const Icon(Icons.link, size: 18),
                    label: const Text('연결'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('로그아웃'),
        content: const Text('정말 로그아웃하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authProvider.notifier).signOut();
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.red400),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
  }

  void _showBusinessInfoSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('사업자정보', style: AppTextStyles.h3),
            const SizedBox(height: 20),
            _buildInfoRow('상호', AppConstants.companyName),
            _buildInfoRow('대표', AppConstants.ceoName),
            _buildInfoRow('사업자등록번호', AppConstants.businessNumber),
            _buildInfoRow('주소', AppConstants.address),
            _buildInfoRow('전화', AppConstants.phone),
            _buildInfoRow('이메일', AppConstants.email),
            const SizedBox(height: 16),
            Text(
              AppConstants.copyright,
              style: AppTextStyles.overline,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.caption),
          ),
        ],
      ),
    );
  }
}
