import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/jetson_service.dart';

/// Jetson 디바이스 연결 상태
class DeviceState {
  final bool isConnected;
  final bool isConnecting;
  final String? serverUrl;
  final String? serverType; // 'tof', 'pose'
  final String? lastIp;
  final int? lastPort;
  final int reconnectAttempts;
  final bool autoDiscoverEnabled;
  final String? errorMessage;
  final String? statusMessage;

  const DeviceState({
    this.isConnected = false,
    this.isConnecting = false,
    this.serverUrl,
    this.serverType,
    this.lastIp,
    this.lastPort,
    this.reconnectAttempts = 0,
    this.autoDiscoverEnabled = true,
    this.errorMessage,
    this.statusMessage,
  });

  DeviceState copyWith({
    bool? isConnected,
    bool? isConnecting,
    String? serverUrl,
    String? serverType,
    String? lastIp,
    int? lastPort,
    int? reconnectAttempts,
    bool? autoDiscoverEnabled,
    String? errorMessage,
    String? statusMessage,
  }) {
    return DeviceState(
      isConnected: isConnected ?? this.isConnected,
      isConnecting: isConnecting ?? this.isConnecting,
      serverUrl: serverUrl ?? this.serverUrl,
      serverType: serverType ?? this.serverType,
      lastIp: lastIp ?? this.lastIp,
      lastPort: lastPort ?? this.lastPort,
      reconnectAttempts: reconnectAttempts ?? this.reconnectAttempts,
      autoDiscoverEnabled: autoDiscoverEnabled ?? this.autoDiscoverEnabled,
      errorMessage: errorMessage,
      statusMessage: statusMessage,
    );
  }

  bool get supportsFrameAnalysis => serverType == 'pose';
  bool get supportsConcentration => serverType == 'tof';
}

class DeviceNotifier extends StateNotifier<DeviceState> {
  DeviceNotifier() : super(const DeviceState()) {
    _jetsonService = JetsonService();
    _jetsonService.addListener(_onJetsonEvent);
  }

  late final JetsonService _jetsonService;

  JetsonService get service => _jetsonService;

  /// Jetson 서버에 연결
  Future<void> connect(String ip, {int port = 8765, String serverType = 'auto'}) async {
    state = state.copyWith(
      isConnecting: true,
      lastIp: ip,
      lastPort: port,
      errorMessage: null,
      statusMessage: '연결 중...',
    );

    await _jetsonService.connect(ip, port: port, serverType: serverType);
  }

  /// 연결 해제
  void disconnect() {
    _jetsonService.disconnect();
    state = state.copyWith(
      isConnected: false,
      isConnecting: false,
      serverUrl: null,
      serverType: null,
      statusMessage: '연결 해제됨',
    );
  }

  /// 자동 검색 후 연결
  Future<void> autoDiscover() async {
    state = state.copyWith(
      isConnecting: true,
      statusMessage: '젯슨 디바이스 검색 중...',
    );

    final ip = await _jetsonService.discoverJetson();
    if (ip != null) {
      await connect(ip);
    } else {
      state = state.copyWith(
        isConnecting: false,
        errorMessage: '네트워크에서 젯슨을 찾을 수 없습니다',
        statusMessage: null,
      );
    }
  }

  /// 자동 검색 토글
  void toggleAutoDiscover(bool enabled) {
    state = state.copyWith(autoDiscoverEnabled: enabled);
  }

  /// Jetson 이벤트 핸들러
  void _onJetsonEvent(JetsonEvent event) {
    switch (event.type) {
      case 'connected':
        state = state.copyWith(
          isConnected: true,
          isConnecting: false,
          serverUrl: event.data['url'],
          statusMessage: '젯슨 서버 연결됨',
          reconnectAttempts: 0,
        );
        break;

      case 'disconnected':
        state = state.copyWith(
          isConnected: false,
          statusMessage: '연결 끊김: ${event.data['reason'] ?? '알 수 없음'}',
        );
        break;

      case 'connecting':
        state = state.copyWith(
          isConnecting: true,
          statusMessage: '재연결 시도 중...',
        );
        break;

      case 'error':
        state = state.copyWith(
          isConnecting: false,
          errorMessage: event.data['error'],
          statusMessage: null,
        );
        break;

      case 'server_type_detected':
        state = state.copyWith(serverType: event.data['serverType']);
        break;
    }
  }

  @override
  void dispose() {
    _jetsonService.removeListener(_onJetsonEvent);
    _jetsonService.disconnect();
    super.dispose();
  }
}

final deviceProvider =
    StateNotifierProvider<DeviceNotifier, DeviceState>((ref) {
  return DeviceNotifier();
});
