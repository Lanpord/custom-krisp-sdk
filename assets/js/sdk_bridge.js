// Custom Krisp SDK - JavaScript Bridge
// Krisp SDK 2.3.5 + JsSIP 3.10.0 Integration

(function(window) {
  'use strict';

  class CustomKrispSDK {
    constructor() {
      this.krispSDK = null;
      this.audioContext = null;
      this.krispFilter = null;
      this.jsSIPUA = null;
      this.currentSession = null;
      this.config = null;
      
      // 콜백 함수들
      this.onStateChange = null;
      this.onCallStateChange = null;
      this.onIncomingCall = null;
      this.onAudioLevel = null;
      this.onRemoteStream = null;
      
      // 상태
      this.state = 'idle';
      this.callState = 'idle';
    }

    // ==========================================
    // Krisp 관련 메서드
    // ==========================================
    
    async initializeKrisp(apiKey) {
      try {
        console.log('[KrispSDK] Initializing...');
        
        this.audioContext = new (window.AudioContext || window.webkitAudioContext)({
          sampleRate: 48000
        });

        if (typeof KrispSDK === 'undefined') {
          throw new Error('KrispSDK not loaded. Check script tag.');
        }

        await KrispSDK.initialize({ 
          apiKey: apiKey,
          models: ['nc', 'bvc']
        });

        this.krispFilter = await KrispSDK.createNoiseFilter(this.audioContext, {
          reductionLevel: 'high',
          mono: true
        });

        console.log('[KrispSDK] Initialized successfully');
        return { success: true };
        
      } catch (error) {
        console.error('[KrispSDK] Initialization failed:', error);
        return { success: false, error: error.message };
      }
    }

    async getFilteredStream() {
      try {
        const rawStream = await navigator.mediaDevices.getUserMedia({
          audio: {
            sampleRate: 48000,
            channelCount: 1,
            echoCancellation: false,
            noiseSuppression: false,
            autoGainControl: true
          },
          video: false
        });

        const source = this.audioContext.createMediaStreamSource(rawStream);
        const destination = this.audioContext.createMediaStreamDestination();
        
        source.connect(this.krispFilter);
        this.krispFilter.connect(destination);
        
        this._setupAudioLevelMonitor(source);
        
        console.log('[KrispSDK] Filtered stream created');
        return { 
          success: true, 
          stream: destination.stream,
          rawStream: rawStream
        };
        
      } catch (error) {
        console.error('[KrispSDK] Failed to get filtered stream:', error);
        return { success: false, error: error.message };
      }
    }

    _setupAudioLevelMonitor(sourceNode) {
      const analyser = this.audioContext.createAnalyser();
      analyser.fftSize = 256;
      sourceNode.connect(analyser);
      
      const dataArray = new Uint8Array(analyser.frequencyBinCount);
      
      const checkLevel = () => {
        if (!this.onAudioLevel) return;
        analyser.getByteFrequencyData(dataArray);
        const average = dataArray.reduce((a, b) => a + b) / dataArray.length;
        const normalizedLevel = average / 255;
        this.onAudioLevel(normalizedLevel);
        requestAnimationFrame(checkLevel);
      };
      
      checkLevel();
    }

    disposeKrisp() {
      if (this.krispFilter) {
        this.krispFilter.disconnect();
        this.krispFilter = null;
      }
      if (this.audioContext) {
        this.audioContext.close();
        this.audioContext = null;
      }
      console.log('[KrispSDK] Disposed');
    }

    // ==========================================
    // JsSIP 관련 메서드
    // ==========================================
    
    async initializeSIP(config) {
      try {
        console.log('[JsSIP] Initializing...');
        this.config = config;
        this._updateState('registering');

        const socket = new JsSIP.WebSocketInterface(config.wsUrl);
        
        const configuration = {
          sockets: [socket],
          uri: config.sipUri,
          authorization_user: config.sipUsername,
          password: config.sipPassword,
          register: config.autoRegister !== false,
          register_expires: 300,
          session_timers: false,
          use_preloaded_route: false
        };

        this.jsSIPUA = new JsSIP.UA(configuration);
        this._setupSIPListeners();
        this.jsSIPUA.start();
        
        return { success: true };
        
      } catch (error) {
        console.error('[JsSIP] Initialization failed:', error);
        this._updateState('error');
        return { success: false, error: error.message };
      }
    }

    _setupSIPListeners() {
      this.jsSIPUA.on('connecting', () => {
        console.log('[JsSIP] Connecting...');
        this._updateState('registering');
      });

      this.jsSIPUA.on('connected', () => {
        console.log('[JsSIP] Connected');
      });

      this.jsSIPUA.on('disconnected', (e) => {
        console.log('[JsSIP] Disconnected', e);
        this._updateState('error');
      });

      this.jsSIPUA.on('registered', () => {
        console.log('[JsSIP] Registered');
        this._updateState('ready');
      });

      this.jsSIPUA.on('unregistered', () => {
        console.log('[JsSIP] Unregistered');
        this._updateState('idle');
      });

      this.jsSIPUA.on('registrationFailed', (data) => {
        console.error('[JsSIP] Registration failed:', data.cause);
        this._updateState('error');
      });

      this.jsSIPUA.on('newRTCSession', (data) => {
        const session = data.session;
        const originator = data.originator;
        
        console.log('[JsSIP] New RTC Session:', originator);

        if (originator === 'remote') {
          this.currentSession = session;
          this._updateCallState('ringing');
          
          if (this.onIncomingCall) {
            this.onIncomingCall({
              callerId: session.remote_identity.uri.user,
              callerNumber: session.remote_identity.uri.user
            });
          }
        }

        session.on('connecting', () => {
          console.log('[JsSIP] Session connecting');
          this._updateCallState('calling');
        });

        session.on('accepted', () => {
          console.log('[JsSIP] Call accepted');
          this._updateCallState('connected');
          
          if (session.connection) {
            session.connection.ontrack = (event) => {
              console.log('[JsSIP] Remote stream received');
              if (this.onRemoteStream && event.streams[0]) {
                this.onRemoteStream(event.streams[0]);
              }
            };
          }
        });

        session.on('ended', () => {
          console.log('[JsSIP] Call ended');
          this._updateCallState('ended');
          setTimeout(() => this._updateCallState('idle'), 1000);
          this.currentSession = null;
        });

        session.on('failed', (data) => {
          console.error('[JsSIP] Call failed:', data.cause);
          this._updateCallState('failed');
          setTimeout(() => this._updateCallState('idle'), 1000);
          this.currentSession = null;
        });
      });
    }

    // ==========================================
    // 통화 제어 메서드
    // ==========================================
    
    async call(target, filteredStream) {
      try {
        console.log('[JsSIP] Calling:', target);
        this._updateCallState('calling');

        const eventHandlers = {
          progress: (data) => {
            console.log('[JsSIP] Call progress:', data.response?.status_code);
          },
          failed: (data) => {
            console.error('[JsSIP] Call failed:', data.cause);
            this._updateCallState('failed');
          },
          ended: (data) => {
            console.log('[JsSIP] Call ended');
            this._updateCallState('ended');
          },
          confirmed: () => {
            console.log('[JsSIP] Call confirmed');
            this._updateCallState('connected');
          }
        };

        const options = {
          eventHandlers: eventHandlers,
          mediaConstraints: { audio: true, video: false },
          mediaStream: filteredStream,
          pcConfig: {
            iceServers: this.config.turnServers || [],
            iceTransportPolicy: 'all',
            bundlePolicy: 'max-bundle',
            rtcpMuxPolicy: 'require'
          }
        };

        this.currentSession = this.jsSIPUA.call(target, options);
        return { success: true };
        
      } catch (error) {
        console.error('[JsSIP] Call error:', error);
        this._updateCallState('failed');
        return { success: false, error: error.message };
      }
    }

    answer(filteredStream) {
      if (!this.currentSession) {
        return { success: false, error: 'No incoming call' };
      }

      try {
        console.log('[JsSIP] Answering call');
        
        const options = {
          mediaConstraints: { audio: true, video: false },
          mediaStream: filteredStream,
          pcConfig: {
            iceServers: this.config.turnServers || []
          }
        };

        this.currentSession.answer(options);
        return { success: true };
        
      } catch (error) {
        console.error('[JsSIP] Answer error:', error);
        return { success: false, error: error.message };
      }
    }

    hangup() {
      if (this.currentSession) {
        console.log('[JsSIP] Hanging up');
        this.currentSession.terminate();
        this.currentSession = null;
      }
    }

    // ==========================================
    // 상태 관리
    // ==========================================
    
    _updateState(state) {
      this.state = state;
      if (this.onStateChange) {
        this.onStateChange(state);
      }
    }

    _updateCallState(state) {
      this.callState = state;
      if (this.onCallStateChange) {
        this.onCallStateChange(state);
      }
    }

    // ==========================================
    // 정리
    // ==========================================
    
    dispose() {
      this.hangup();
      if (this.jsSIPUA) {
        this.jsSIPUA.stop();
        this.jsSIPUA = null;
      }
      this.disposeKrisp();
      console.log('[CustomKrispSDK] Disposed');
    }
  }

  window.CustomKrispSDKBridge = CustomKrispSDK;
  
})(window);
