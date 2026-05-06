import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/session.dart';
import '../config/constants.dart';

/// 공유 서비스
/// 세션 성과 카드 이미지 생성 → 공유
/// React: ShareModal.jsx 참고
/// share_plus 사용
/// © 2026 LightOn Plus Lab

class ShareContent {
  final String title;
  final String description;
  final String image; // 이모지
  final List<ShareStat>? stats;

  const ShareContent({
    required this.title,
    required this.description,
    this.image = '🛡️',
    this.stats,
  });
}

class ShareStat {
  final String label;
  final String value;

  const ShareStat({required this.label, required this.value});
}

class ShareService {
  /// 세션 데이터로 공유 콘텐츠 생성
  static ShareContent createSessionContent(SessionRecord session) {
    return ShareContent(
      title: 'FocusGuard 세션 결과 🎯',
      description:
          '${session.durationMinutes}분 동안 집중했어요!',
      image: session.averagePostureScore >= 80 ? '🏆' : '🛡️',
      stats: [
        ShareStat(label: '자세 점수', value: '${session.averagePostureScore}점'),
        ShareStat(label: '집중도', value: '${session.averageFocusScore}%'),
        ShareStat(label: '시간', value: '${session.durationMinutes}분'),
      ],
    );
  }

  /// 시스템 공유 (share_plus)
  static Future<bool> shareNative(ShareContent content) async {
    try {
      final text = _buildShareText(content);
      await Share.share(text);
      return true;
    } catch (e) {
      debugPrint('[Share] 공유 실패: $e');
      return false;
    }
  }

  /// 텍스트 복사
  static String buildCopyText(ShareContent content) {
    return _buildShareText(content);
  }

  /// SMS 공유
  static String buildSmsText(ShareContent content) {
    return _buildShareText(content);
  }

  /// 이메일 공유
  static Map<String, String> buildEmailContent(ShareContent content) {
    return {
      'subject': content.title,
      'body':
          '${content.description}\n\n${content.stats?.map((s) => '${s.label}: ${s.value}').join('\n') ?? ''}\n\n- FocusGuard by ${AppConstants.companyNameEn}',
    };
  }

  /// 공유 텍스트 빌드
  static String _buildShareText(ShareContent content) {
    final buffer = StringBuffer();
    buffer.writeln(content.title);
    buffer.writeln(content.description);
    buffer.writeln();

    if (content.stats != null) {
      for (final stat in content.stats!) {
        buffer.writeln('${stat.label}: ${stat.value}');
      }
      buffer.writeln();
    }

    buffer.writeln('${AppConstants.shareHashtag} ${AppConstants.shareUrl}');
    buffer.writeln(AppConstants.copyright);

    return buffer.toString();
  }

  /// RepaintBoundary 캡처 → 이미지 파일 저장 → 공유
  static Future<bool> shareAsImage(GlobalKey repaintKey) async {
    try {
      final boundary = repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return false;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return false;

      final pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = File(
          '${tempDir.path}/focusguard_session_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'FocusGuard 세션 결과 🎯\n${AppConstants.shareHashtag}',
      );

      return true;
    } catch (e) {
      debugPrint('[Share] 이미지 공유 실패: $e');
      return false;
    }
  }
}
