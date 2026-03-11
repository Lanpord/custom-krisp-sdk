/// SDK 전체 상태
enum SdkState {
  idle,
  initializing,
  registering,
  ready,
  error,
}

/// 통화 상태
enum CallState {
  idle,
  calling,
  ringing,
  connected,
  ended,
  failed,
}

/// 메시지 타입 (채팅용)
enum MessageType {
  system,
  caller,
  callee,
}
