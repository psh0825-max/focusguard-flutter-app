import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '../config/theme.dart';
import '../widgets/glass_card.dart';

/// 비상 연락처 화면
/// 연락처 저장 + SOS 버튼
/// React: EmergencyContacts.jsx 참고
/// © 2026 LightOn Plus Lab

class EmergencyContact {
  final String id;
  String name;
  String phone;
  String relation; // parent, teacher, guardian, other

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    this.relation = 'parent',
  });

  String get relationLabel {
    switch (relation) {
      case 'parent':
        return '부모님';
      case 'teacher':
        return '선생님';
      case 'guardian':
        return '보호자';
      default:
        return '기타';
    }
  }

  String get avatar => name.isNotEmpty ? name[0] : '?';

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      relation: json['relation'] ?? 'parent',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'relation': relation,
      };
}

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  List<EmergencyContact> _contacts = [];
  bool _isLoading = true;
  bool _alertSending = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('emergency_contacts');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _contacts = list.map((e) => EmergencyContact.fromJson(e)).toList();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveContacts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'emergency_contacts',
      jsonEncode(_contacts.map((c) => c.toJson()).toList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      appBar: AppBar(
        title: const Text('비상 연락처'),
        backgroundColor: AppColors.bgPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 연락처 목록
            GlassCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('비상 연락처', style: AppTextStyles.h3),
                      GestureDetector(
                        onTap: () => _showAddDialog(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: AppGradients.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '+ 추가',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_contacts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        '등록된 연락처가 없습니다',
                        style: AppTextStyles.caption,
                      ),
                    )
                  else
                    ..._contacts.map((c) => _buildContactItem(c)),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // SOS 버튼
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _alertSending ? null : _handleEmergency,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _alertSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('🚨', style: TextStyle(fontSize: 20)),
                label: Text(
                  _alertSending ? '전송 중...' : '비상 연락 보내기',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 테스트 알림
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _contacts.isNotEmpty
                    ? () => _sendSMS(_contacts.first.phone, '테스트 메시지입니다.')
                    : null,
                icon: const Text('🧪', style: TextStyle(fontSize: 16)),
                label: const Text('테스트 알림 보내기'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(EmergencyContact contact) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // 아바타
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.secondary,
            ),
            child: Center(
              child: Text(
                contact.avatar,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          // 이름 + 전화번호
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(contact.name, style: AppTextStyles.bodyBold),
                const SizedBox(height: 2),
                Text(
                  _formatPhone(contact.phone),
                  style: AppTextStyles.caption,
                ),
                Text(
                  contact.relationLabel,
                  style: AppTextStyles.overline,
                ),
              ],
            ),
          ),
          // 액션 버튼
          _circleButton('📞', () => _callPhone(contact.phone)),
          const SizedBox(width: 6),
          _circleButton(
              '💬', () => _sendSMS(contact.phone, 'FocusGuard 앱에서 보냅니다.')),
          const SizedBox(width: 6),
          _circleButton('✏️', () => _showEditDialog(contact)),
        ],
      ),
    );
  }

  Widget _circleButton(String emoji, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.bgTertiary,
        ),
        child: Center(
          child: Text(emoji, style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }

  String _formatPhone(String phone) {
    if (phone.length == 11) {
      return '${phone.substring(0, 3)}-${phone.substring(3, 7)}-${phone.substring(7)}';
    }
    return phone;
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _sendSMS(String phone, String message) async {
    final uri = Uri.parse('sms:$phone?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _handleEmergency() async {
    if (_contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('등록된 비상연락처가 없습니다')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSecondary,
        title: const Text('🚨 비상 연락'),
        content: const Text('비상 연락을 보내시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red400),
            child: const Text('보내기'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _alertSending = true);

    // 첫 번째 연락처에게 SMS 발송
    final contact = _contacts.first;
    await _sendSMS(contact.phone, '[FocusGuard 비상알림] ${contact.name}님에게 도움이 필요합니다!');

    setState(() => _alertSending = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${contact.name}에게 비상 알림을 보냈습니다')),
      );
    }
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String relation = 'parent';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('연락처 추가', style: AppTextStyles.h3),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: '이름',
                  hintText: '이름을 입력하세요',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: '전화번호',
                  hintText: '01012345678',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: relation,
                decoration: const InputDecoration(labelText: '관계'),
                dropdownColor: AppColors.bgSecondary,
                items: const [
                  DropdownMenuItem(value: 'parent', child: Text('부모님')),
                  DropdownMenuItem(value: 'teacher', child: Text('선생님')),
                  DropdownMenuItem(value: 'guardian', child: Text('보호자')),
                  DropdownMenuItem(value: 'other', child: Text('기타')),
                ],
                onChanged: (v) => setModalState(() => relation = v!),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty ||
                            phoneCtrl.text.trim().isEmpty) {
                          return;
                        }
                        final contact = EmergencyContact(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                          relation: relation,
                        );
                        _contacts.add(contact);
                        _saveContacts();
                        setState(() {});
                        Navigator.pop(ctx);
                      },
                      child: const Text('저장'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditDialog(EmergencyContact contact) {
    final nameCtrl = TextEditingController(text: contact.name);
    final phoneCtrl = TextEditingController(text: contact.phone);
    String relation = contact.relation;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('연락처 수정', style: AppTextStyles.h3),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '이름'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: '전화번호'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: relation,
                decoration: const InputDecoration(labelText: '관계'),
                dropdownColor: AppColors.bgSecondary,
                items: const [
                  DropdownMenuItem(value: 'parent', child: Text('부모님')),
                  DropdownMenuItem(value: 'teacher', child: Text('선생님')),
                  DropdownMenuItem(value: 'guardian', child: Text('보호자')),
                  DropdownMenuItem(value: 'other', child: Text('기타')),
                ],
                onChanged: (v) => setModalState(() => relation = v!),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _contacts.removeWhere((c) => c.id == contact.id);
                        _saveContacts();
                        setState(() {});
                        Navigator.pop(ctx);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red400,
                        side: const BorderSide(color: AppColors.red400),
                      ),
                      child: const Text('삭제'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        contact.name = nameCtrl.text.trim();
                        contact.phone = phoneCtrl.text.trim();
                        contact.relation = relation;
                        _saveContacts();
                        setState(() {});
                        Navigator.pop(ctx);
                      },
                      child: const Text('저장'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
