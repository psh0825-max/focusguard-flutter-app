import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../widgets/glass_card.dart';

/// 랭킹 위젯
/// 주간/월간 자세 점수 랭킹
/// React: firestore.js의 getWeeklyRanking, getMonthlyRanking 참고
/// Firestore: rankings/weekly, rankings/monthly
/// © 2026 LightOn Plus Lab

class RankingEntry {
  final int rank;
  final String uid;
  final String nickname;
  final int score;
  final double focusHours;

  const RankingEntry({
    required this.rank,
    required this.uid,
    required this.nickname,
    required this.score,
    this.focusHours = 0,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json, int rank) {
    return RankingEntry(
      rank: rank,
      uid: json['id'] ?? json['uid'] ?? '',
      nickname: json['nickname'] ?? '익명',
      score: json['score'] ?? 0,
      focusHours: (json['focusHours'] as num?)?.toDouble() ?? 0,
    );
  }
}

class RankingWidget extends StatefulWidget {
  final String? currentUserId;
  final List<RankingEntry> weeklyRanking;
  final List<RankingEntry> monthlyRanking;
  final bool isLoading;

  const RankingWidget({
    super.key,
    this.currentUserId,
    this.weeklyRanking = const [],
    this.monthlyRanking = const [],
    this.isLoading = false,
  });

  @override
  State<RankingWidget> createState() => _RankingWidgetState();
}

class _RankingWidgetState extends State<RankingWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 탭 선택
        Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text('랭킹', style: AppTextStyles.h3),
            const Spacer(),
            _buildTab(0, '주간'),
            const SizedBox(width: 8),
            _buildTab(1, '월간'),
          ],
        ),
        const SizedBox(height: 16),

        if (widget.isLoading) ...[
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(
                color: AppColors.emerald500,
              ),
            ),
          ),
        ] else ...[
          _buildRankingList(
            _tabController.index == 0
                ? widget.weeklyRanking
                : widget.monthlyRanking,
          ),
        ],
      ],
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _tabController.index == index;
    return GestureDetector(
      onTap: () => _tabController.animateTo(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.emerald500.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.emerald500.withValues(alpha: 0.5)
                : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.emerald400 : AppColors.textMuted,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildRankingList(List<RankingEntry> entries) {
    if (entries.isEmpty) {
      return GlassCard(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('🏅', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 12),
                Text(
                  '아직 랭킹 데이터가 없어요',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '세션을 완료하면 랭킹에 등록됩니다',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 상위 3명 포디움
    final top3 = entries.take(3).toList();
    final rest = entries.length > 3 ? entries.sublist(3) : <RankingEntry>[];

    return Column(
      children: [
        // 포디움
        if (top3.isNotEmpty) _buildPodium(top3),
        const SizedBox(height: 16),

        // 나머지 순위
        ...rest.map((entry) => _buildRankRow(entry)),
      ],
    );
  }

  Widget _buildPodium(List<RankingEntry> top3) {
    return GlassCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (top3.length > 1)
            _buildPodiumItem(top3[1], 60, '🥈'),
          if (top3.isNotEmpty)
            _buildPodiumItem(top3[0], 80, '🥇'),
          if (top3.length > 2)
            _buildPodiumItem(top3[2], 50, '🥉'),
        ],
      ),
    );
  }

  Widget _buildPodiumItem(RankingEntry entry, double height, String medal) {
    final isMe = entry.uid == widget.currentUserId;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(medal, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 6),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isMe ? AppGradients.primary : AppGradients.secondary,
            border: isMe
                ? Border.all(color: AppColors.emerald400, width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              entry.nickname.isNotEmpty ? entry.nickname[0] : '?',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.nickname,
          style: AppTextStyles.captionBold.copyWith(
            color: isMe ? AppColors.emerald400 : AppColors.textPrimary,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${entry.score}점',
          style: AppTextStyles.overline.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 64,
          height: height,
          decoration: BoxDecoration(
            gradient: entry.rank == 1
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFD700), Color(0xFFDAA520)],
                  )
                : entry.rank == 2
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFC0C0C0), Color(0xFF808080)],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFCD7F32), Color(0xFF8B4513)],
                      ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
        ),
      ],
    );
  }

  Widget _buildRankRow(RankingEntry entry) {
    final isMe = entry.uid == widget.currentUserId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        borderColor: isMe
            ? AppColors.emerald500.withValues(alpha: 0.3)
            : null,
        backgroundColor: isMe
            ? AppColors.emerald500.withValues(alpha: 0.05)
            : null,
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '#${entry.rank}',
                style: AppTextStyles.bodyBold.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.bgTertiary,
              ),
              child: Center(
                child: Text(
                  entry.nickname.isNotEmpty ? entry.nickname[0] : '?',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                entry.nickname,
                style: AppTextStyles.body.copyWith(
                  color: isMe ? AppColors.emerald400 : null,
                ),
              ),
            ),
            Text(
              '${entry.score}점',
              style: AppTextStyles.bodyBold.copyWith(
                color: isMe ? AppColors.emerald400 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
