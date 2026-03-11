import 'dart:js_interop';

/// TURN 서버 설정
class TurnServerConfig {
  final String urls;
  final String username;
  final String credential;

  const TurnServerConfig({
    required this.urls,
    required this.username,
    required this.credential,
  });

  Map<String, dynamic> toJson() => {
    'urls': urls,
    'username': username,
    'credential': credential,
  };

  JSObject toJsObject() {
    return {
      'urls': urls.toJS,
      'username': username.toJS,
      'credential': credential.toJS,
    }.jsify() as JSObject;
  }
}

/// Krisp + Asterisk 설정
class KrispAsteriskConfig {
  final String krispApiKey;
  final String asteriskWsUrl;
  final String sipUri;
  final String sipUsername;
  final String sipPassword;
  final List<TurnServerConfig> turnServers;
  final bool autoRegister;

  const KrispAsteriskConfig({
    required this.krispApiKey,
    required this.asteriskWsUrl,
    required this.sipUri,
    required this.sipUsername,
    required this.sipPassword,
    this.turnServers = const [],
    this.autoRegister = true,
  });

  JSObject toSipConfig() {
    final turnServersJs = turnServers.map((t) => t.toJsObject()).toList();
    
    return {
      'wsUrl': asteriskWsUrl.toJS,
      'sipUri': sipUri.toJS,
      'sipUsername': sipUsername.toJS,
      'sipPassword': sipPassword.toJS,
      'autoRegister': autoRegister.toJS,
      'turnServers': turnServersJs.jsify(),
    }.jsify() as JSObject;
  }
}
