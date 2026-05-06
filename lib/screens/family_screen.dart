import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../services/family_service.dart';
import '../widgets/glass_card.dart';

/// 가족 연동 화면
/// 보호자 모드: 코드 생성 + 학생 목록 모니터링
/// 학생 모드: 코드 입력 + 연결된 보호자 표시
/// React: firestore.js 참고
/// © 2026 LightOn Plus Lab

class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  final FamilyService _familyService = FamilyService();
  final TextEditingController _codeController = TextEditingController();
  bool _isGuardianMode = false;
  String? _generatedCode;
  bool _isLoading = false;
  bool _isLinking = false;
  List<FamilyMember> _students = [];

  @override
  void initState() {
    super.initState();
    _loadFamilyCode();
  }

  Future<void> _loadFamilyCode() async {
    final code = await _familyService.loadFamilyCode();
    if (code != null) {
      setState(() {
        _generatedCode = code;
        _isGuardianMode = true;
      });
      _loadStudents();
    }
  }

  Future<void> _loadStudents() async {
    final uid = ref.read(authProvider).user?.uid;
    if (uid == null) return;
    final students = await _familyService.getLinkedStudents(uid);
    setState(() => _students = students);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 헤더
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Text('가족 연동', style: AppTextStyles.h1),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 16),

                  // 역할 선택
                  _buildRoleSelector(),
                  const SizedBox(height: 24),

                  if (_isGuardianMode) ...[
                    // 보호자 모드
                    _buildGuardianMode(),
                  ] else ...[
                    // 학생 모드
                    _buildStudentMode(),
                  ],

                  const SizedBox(height: 100),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 역할 선택 (보호자/학생)
  Widget _buildRoleSelector() {
    return GlassCard(
      child: Row(
        children: [
          Expanded(
            child: _RoleButton(
              icon: Icons.school_outlined,
              label: '학생',
              isSelected: !_isGuardianMode,
              onTap: () => setState(() => _isGuardianMode = false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _RoleButton(
              icon: Icons.family_restroom_outlined,
              label: '보호자',
              isSelected: _isGuardianMode,
              onTap: () => setState(() => _isGuardianMode = true),
            ),
          ),
        ],
      ),
    );
  }

  /// 보호자 모드 UI
  Widget _buildGuardianMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 코드 생성/표시
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code, color: AppColors.emerald400, size: 22),
                  const SizedBox(width: 8),
                  Text('보호자 코드', style: AppTextStyles.h3),
                ],
              ),
              const SizedBox(height: 12),
              if (_generatedCode != null) ...[
                Text(
                  '학생에게 아래 코드를 알려주세요:',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 12),
                // 코드 표시
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _generatedCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('코드가 복사되었습니다')),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _generatedCode!,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 6,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.copy, color: Colors.white, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Text(
                  '코드를 생성하면 학생이 입력하여 연결할 수 있습니다.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _generateCode,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add, size: 18),
                    label: Text(_isLoading ? '생성 중...' : '코드 생성'),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 연결된 학생 목록
        Text('연결된 학생', style: AppTextStyles.h3),
        const SizedBox(height: 12),

        if (_students.isEmpty) ...[
          GlassCard(
            child: Column(
              children: [
                const Text('👨‍👩‍👧', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(
                  '아직 연결된 학생이 없습니다',
                  style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  '학생이 보호자 코드를 입력하면\n여기에 나타납니다',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ] else ...[
          ...(_students.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _StudentCard(student: s),
              ))),
        ],
      ],
    );
  }

  /// 학생 모드 UI
  Widget _buildStudentMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.link, color: AppColors.violet400, size: 22),
                  const SizedBox(width: 8),
                  Text('보호자 연결', style: AppTextStyles.h3),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '보호자에게 받은 6자리 코드를 입력하세요',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                ),
                decoration: InputDecoration(
                  hintText: 'ABC123',
                  counterText: '',
                  hintStyle: TextStyle(
                    color: AppColors.textDisabled,
                    letterSpacing: 6,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLinking ? null : _linkWithCode,
                  icon: _isLinking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.link, size: 18),
                  label: Text(_isLinking ? '연결 중...' : '연결하기'),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 안내 카드
        GlassCard(
          backgroundColor: AppColors.violet500.withValues(alpha: 0.1),
          borderColor: AppColors.violet500.withValues(alpha: 0.2),
          child: Column(
            children: [
              Row(
                children: [
                  const Text('💡', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text('연결하면?',
                      style: AppTextStyles.bodyBold
                          .copyWith(color: AppColors.violet400)),
                ],
              ),
              const SizedBox(height: 12),
              _buildBullet('보호자가 나의 자세를 실시간으로 확인할 수 있어요'),
              _buildBullet('나쁜 자세 경고가 보호자에게도 전달돼요'),
              _buildBullet('세션 리포트를 보호자와 공유할 수 있어요'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: AppTextStyles.caption.copyWith(color: AppColors.violet400)),
          Expanded(
            child: Text(text, style: AppTextStyles.caption),
          ),
        ],
      ),
    );
  }

  Future<void> _generateCode() async {
    final uid = ref.read(authProvider).user?.uid;
    if (uid == null) return;

    setState(() => _isLoading = true);
    final code = await _familyService.generateFamilyCode(uid);
    setState(() {
      _generatedCode = code;
      _isLoading = false;
    });
  }

  Future<void> _linkWithCode() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('6자리 코드를 입력해주세요')),
      );
      return;
    }

    final uid = ref.read(authProvider).user?.uid;
    if (uid == null) return;

    setState(() => _isLinking = true);
    final success = await _familyService.linkWithCode(uid, code);
    setState(() => _isLinking = false);

    if (success) {
      _codeController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ 보호자와 연결되었습니다!')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ 코드가 올바르지 않습니다')),
        );
      }
    }
  }
}

/// 역할 선택 버튼
class _RoleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.emerald500.withValues(alpha: 0.15)
              : AppColors.bgTertiary,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.emerald500.withValues(alpha: 0.5)
                : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.emerald400 : AppColors.textMuted,
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.emerald400 : AppColors.textMuted,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 학생 카드 (보호자 모니터링 뷰)
class _StudentCard extends StatelessWidget {
  final FamilyMember student;

  const _StudentCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          // 아바타 + 온라인 상태
          Stack(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppGradients.secondary,
                ),
                child: Center(
                  child: Text(
                    student.displayName.isNotEmpty
                        ? student.displayName[0]
                        : '?',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              if (student.isOnline)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.emerald500,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.bgPrimary, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.displayName, style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(
                  student.isOnline ? '지금 공부 중' : '오프라인',
                  style: AppTextStyles.caption.copyWith(
                    color: student.isOnline
                        ? AppColors.emerald400
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          // 자세 점수 표시
          if (student.lastPostureScore != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _scoreColor(student.lastPostureScore!).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${student.lastPostureScore}점',
                style: TextStyle(
                  color: _scoreColor(student.lastPostureScore!),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.postureGood;
    if (score >= 50) return AppColors.postureWarning;
    return AppColors.postureBad;
  }
}
