import 'dart:js_interop';
import 'package:flutter/material.dart';
import '../interop/js_loader.dart';
import '../interop/sdk_bridge_js.dart';

/// Krisp 오디오 처리 서비스
class KrispService {
  SdkBridgeJS? _bridge;
  
  Future<void> initialize(String apiKey) async {
    _bridge = JsLoader.createBridge();
    
    final result = await _bridge!.initializeKrisp(apiKey).toDart;
    final resultObj = result as JSObject;
    
    final success = resultObj.getProperty('success'.toJS).dartify() as bool;
    if (!success) {
      final error = resultObj.getProperty('error'.toJS).dartify() as String?;
      throw Exception('Krisp initialization failed: $error');
    }
    
    debugPrint('[KrispService] Initialized');
  }

  Future<JSObject> getFilteredStream() async {
    if (_bridge == null) throw Exception('Krisp not initialized');
    
    final result = await _bridge!.getFilteredStream().toDart;
    final resultObj = result as JSObject;
    
    final success = resultObj.getProperty('success'.toJS).dartify() as bool;
    if (!success) {
      final error = resultObj.getProperty('error'.toJS).dartify() as String?;
      throw Exception('Failed to get filtered stream: $error');
    }
    
    return resultObj.getProperty('stream'.toJS) as JSObject;
  }

  void dispose() {
    _bridge?.disposeKrisp();
    debugPrint('[KrispService] Disposed');
  }
}
