import 'dart:html' as html;
import 'package:flutter/material.dart';

/// JavaScript 라이브러리 로드 유틸리티
class JsLoader {
  static bool _krispLoaded = false;
  static bool _jssipLoaded = false;
  static bool _bridgeLoaded = false;

  static bool get isReady => _krispLoaded && _jssipLoaded && _bridgeLoaded;

  static void checkLibraries() {
    _krispLoaded = html.window.hasProperty('KrispSDK');
    _jssipLoaded = html.window.hasProperty('JsSIP');
    _bridgeLoaded = html.window.hasProperty('CustomKrispSDKBridge');

    debugPrint('[JsLoader] KrispSDK: $_krispLoaded, JsSIP: $_jssipLoaded, Bridge: $_bridgeLoaded');
  }

  static dynamic createBridge() {
    checkLibraries();
    
    if (!isReady) {
      throw Exception('Required JavaScript libraries not loaded. '
          'Please include KrispSDK, JsSIP, and sdk_bridge.js in index.html');
    }

    final bridge = html.window.callMethod('CustomKrispSDKBridge', []);
    return bridge;
  }
}
