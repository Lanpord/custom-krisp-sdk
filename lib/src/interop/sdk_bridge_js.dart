@JS()
library sdk_bridge;

import 'dart:js_interop';

@JS('window.CustomKrispSDKBridge')
external JSObject get _bridgeConstructor;

/// JavaScript SDK Bridge 클래스
extension type SdkBridgeJS._(JSObject _) implements JSObject {
  external SdkBridgeJS();
  
  external set onStateChange(JSFunction? callback);
  external set onCallStateChange(JSFunction? callback);
  external set onIncomingCall(JSFunction? callback);
  external set onAudioLevel(JSFunction? callback);
  external set onRemoteStream(JSFunction? callback);
  
  external JSPromise<JSObject> initializeKrisp(String apiKey);
  external JSPromise<JSObject> getFilteredStream();
  external void disposeKrisp();
  
  external JSPromise<JSObject> initializeSIP(JSObject config);
  external JSPromise<JSObject> call(String target, JSObject stream);
  external JSObject answer(JSObject stream);
  external void hangup();
  external void dispose();
}
