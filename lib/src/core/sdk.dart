import 'dart:js_interop';
import 'package:flutter/material.dart';
import '../services/krisp_service.dart';
import '../services/sip_service.dart';
import '../models/enums.dart';
import '../core/config.dart';

export '../services/sip_service.dart' show IncomingCallEvent;

/// Custom Krisp SDK 메인 클래스
/// 
/// 사용법:
/// ```dart
/// final sdk = CustomKrispSdk();
/// await sdk.initialize(config);
/// sdk.startCall('sip:target@asterisk');
/// ```
class CustomKrispSdk {
  final KrispService _krispService = KrispService();
  final SipService _sipService = SipService();
  
  bool _isInitialized = false;
  JSObject? _filteredStream;

  Stream<SdkState> get onStateChange => _sipService.onStateChange;
  Stream<CallState> get onCallStateChange => _sipService.onCallStateChange;
  Stream<IncomingCallEvent> get onIncomingCall => _sipService.onIncomingCall;
  Stream<double> get onAudioLevel => _sipService.onAudioLevel;

  SdkState _currentState = SdkState.idle;
  CallState _currentCallState = CallState.idle;

  SdkState get currentState => _currentState;
  CallState get currentCallState => _currentCallState;

  Future<void> initialize(KrispAsteriskConfig config) async {
    if (_isInitialized) return;

    try {
      debugPrint('[CustomKrispSdk] Initializing Krisp...');
      await _krispService.initialize(config.krispApiKey);

      debugPrint('[CustomKrispSdk] Initializing SIP...');
      await _sipService.initialize(config);

      _sipService.onStateChange.listen((state) => _currentState = state);
      _sipService.onCallStateChange.listen((state) => _currentCallState = state);

      _isInitialized = true;
      debugPrint('[CustomKrispSdk] Fully initialized');
      
    } catch (e) {
      debugPrint('[CustomKrispSdk] Initialization error: $e');
      rethrow;
    }
  }

  Future<void> startCall(String target) async {
    if (!_isInitialized) throw Exception('SDK not initialized');
    
    try {
      debugPrint('[CustomKrispSdk] Getting filtered stream...');
      _filteredStream = await _krispService.getFilteredStream();
      
      debugPrint('[CustomKrispSdk] Starting call to $target...');
      await _sipService.call(target, _filteredStream!);
      
    } catch (e) {
      debugPrint('[CustomKrispSdk] Start call error: $e');
      rethrow;
    }
  }

  Future<void> answerCall() async {
    if (!_isInitialized) throw Exception('SDK not initialized');
    
    try {
      _filteredStream = await _krispService.getFilteredStream();
      await _sipService.answer(_filteredStream!);
      
    } catch (e) {
      debugPrint('[CustomKrispSdk] Answer error: $e');
      rethrow;
    }
  }

  Future<void> hangup() async {
    _sipService.hangup();
    _filteredStream = null;
  }

  void dispose() {
    _sipService.dispose();
    _krispService.dispose();
    _isInitialized = false;
    debugPrint('[CustomKrispSdk] Disposed');
  }
}
