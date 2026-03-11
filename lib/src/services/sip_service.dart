import 'dart:js_interop';
import 'dart:async';
import 'package:flutter/material.dart';
import '../interop/js_loader.dart';
import '../interop/sdk_bridge_js.dart';
import '../core/config.dart';
import '../models/enums.dart';

class IncomingCallEvent {
  final String callerId;
  final String callerNumber;
  
  IncomingCallEvent({required this.callerId, required this.callerNumber});
}

/// SIP 통화 서비스
class SipService {
  SdkBridgeJS? _bridge;
  
  final _stateController = StreamController<SdkState>.broadcast();
  final _callStateController = StreamController<CallState>.broadcast();
  final _incomingCallController = StreamController<IncomingCallEvent>.broadcast();
  final _audioLevelController = StreamController<double>.broadcast();
  
  Stream<SdkState> get onStateChange => _stateController.stream;
  Stream<CallState> get onCallStateChange => _callStateController.stream;
  Stream<IncomingCallEvent> get onIncomingCall => _incomingCallController.stream;
  Stream<double> get onAudioLevel => _audioLevelController.stream;

  Future<void> initialize(KrispAsteriskConfig config) async {
    _bridge = JsLoader.createBridge();
    
    _setupCallbacks();
    
    final result = await _bridge!.initializeSIP(config.toSipConfig()).toDart;
    final resultObj = result as JSObject;
    
    final success = resultObj.getProperty('success'.toJS).dartify() as bool;
    if (!success) {
      final error = resultObj.getProperty('error'.toJS).dartify() as String?;
      throw Exception('SIP initialization failed: $error');
    }
    
    debugPrint('[SipService] Initialized');
  }

  void _setupCallbacks() {
    _bridge!.onStateChange = ((String state) {
      debugPrint('[SipService] State: $state');
      _stateController.add(_parseSdkState(state));
    }).toJS;
    
    _bridge!.onCallStateChange = ((String state) {
      debugPrint('[SipService] Call State: $state');
      _callStateController.add(_parseCallState(state));
    }).toJS;
    
    _bridge!.onIncomingCall = ((JSObject data) {
      final callerId = data.getProperty('callerId'.toJS).dartify() as String;
      final callerNumber = data.getProperty('callerNumber'.toJS).dartify() as String;
      
      _incomingCallController.add(IncomingCallEvent(
        callerId: callerId,
        callerNumber: callerNumber,
      ));
    }).toJS;
    
    _bridge!.onAudioLevel = ((double level) {
      _audioLevelController.add(level);
    }).toJS;
  }

  Future<void> call(String target, JSObject filteredStream) async {
    if (_bridge == null) throw Exception('SIP not initialized');
    
    final result = await _bridge!.call(target, filteredStream).toDart;
    final resultObj = result as JSObject;
    
    final success = resultObj.getProperty('success'.toJS).dartify() as bool;
    if (!success) {
      final error = resultObj.getProperty('error'.toJS).dartify() as String?;
      throw Exception('Call failed: $error');
    }
  }

  Future<void> answer(JSObject filteredStream) async {
    if (_bridge == null) throw Exception('SIP not initialized');
    
    final result = _bridge!.answer(filteredStream);
    final success = result.getProperty('success'.toJS).dartify() as bool;
    
    if (!success) {
      final error = result.getProperty('error'.toJS).dartify() as String?;
      throw Exception('Answer failed: $error');
    }
  }

  void hangup() {
    _bridge?.hangup();
  }

  void dispose() {
    _bridge?.dispose();
    _stateController.close();
    _callStateController.close();
    _incomingCallController.close();
    _audioLevelController.close();
    debugPrint('[SipService] Disposed');
  }

  SdkState _parseSdkState(String state) {
    switch (state) {
      case 'initializing': return SdkState.initializing;
      case 'registering': return SdkState.registering;
      case 'ready': return SdkState.ready;
      case 'error': return SdkState.error;
      default: return SdkState.idle;
    }
  }

  CallState _parseCallState(String state) {
    switch (state) {
      case 'calling': return CallState.calling;
      case 'ringing': return CallState.ringing;
      case 'connected': return CallState.connected;
      case 'ended': return CallState.ended;
      case 'failed': return CallState.failed;
      default: return CallState.idle;
    }
  }
}
