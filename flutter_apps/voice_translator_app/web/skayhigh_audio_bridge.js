// SkayHigh Web Audio Bridge: Real-Time Voice Changer DSP, Ringing Tones,
// Multi-Language Speech Recognition/Synthesis, and Offline Mesh BroadcastChannel.
(function (global) {
  'use strict';

  var AudioCtx = global.AudioContext || global.webkitAudioContext;
  var ctx = null;
  var activePreset = {
    id: 'normal',
    pitchSemitones: 0.0,
    playbackRate: 1.0,
    warmthDrive: 0.0,
    roboticRingHz: 0.0,
    echoMix: 0.0,
    echoDelayMs: 95
  };

  // Ringing state
  var ringInterval = null;
  var ringbackInterval = null;
  var unlocked = false;

  // DSP pipeline state
  var dspNodes = null;
  var pcmListener = null;

  function ensureCtx() {
    if (!AudioCtx) return null;
    if (!ctx) {
      ctx = new AudioCtx();
    }
    if (ctx.state === 'suspended') {
      ctx.resume().catch(function () {});
    }
    return ctx;
  }

  function unlockAudio() {
    if (unlocked) return;
    var c = ensureCtx();
    if (c && c.state === 'running') {
      unlocked = true;
    }
  }

  if (typeof document !== 'undefined') {
    ['pointerdown', 'touchstart', 'keydown', 'click'].forEach(function (ev) {
      document.addEventListener(ev, unlockAudio, { passive: true });
    });
  }

  function playToneBurst(freq1, freq2, startOffsetSec, durationSec, peakGain, type) {
    var c = ensureCtx();
    if (!c) return;
    try {
      var now = c.currentTime + startOffsetSec;
      var master = c.createGain();
      master.gain.setValueAtTime(0.0001, now);
      master.gain.exponentialRampToValueAtTime(peakGain, now + 0.02);
      master.gain.setValueAtTime(peakGain, now + Math.max(0.03, durationSec - 0.05));
      master.gain.exponentialRampToValueAtTime(0.0001, now + durationSec);
      master.connect(c.destination);

      var o1 = c.createOscillator();
      o1.type = type || 'sine';
      o1.frequency.setValueAtTime(freq1, now);
      o1.connect(master);
      o1.start(now);
      o1.stop(now + durationSec + 0.02);

      if (freq2 && freq2 > 0) {
        var o2 = c.createOscillator();
        o2.type = type || 'sine';
        o2.frequency.setValueAtTime(freq2, now);
        o2.connect(master);
        o2.start(now);
        o2.stop(now + durationSec + 0.02);
      }
    } catch (_) {}
  }

  function startIncomingRingtone() {
    stopAllTones();
    var fireCycle = function () {
      // Melodic pleasant twin-chime incoming ring
      playToneBurst(659.25, 830.61, 0.00, 0.28, 0.22, 'triangle');
      playToneBurst(987.77, 783.99, 0.30, 0.34, 0.22, 'triangle');
      playToneBurst(659.25, 830.61, 0.78, 0.28, 0.20, 'triangle');
      playToneBurst(987.77, 1174.66, 1.08, 0.42, 0.22, 'triangle');
    };
    fireCycle();
    ringInterval = setInterval(fireCycle, 2400);
  }

  function startOutgoingRingback() {
    stopAllTones();
    var fireCycle = function () {
      // Classic carrier dual-tone ringback (440 Hz + 480 Hz)
      playToneBurst(440.0, 480.0, 0.00, 1.05, 0.16, 'sine');
    };
    fireCycle();
    ringbackInterval = setInterval(fireCycle, 2800);
  }

  function playConnectedChime() {
    stopAllTones();
    playToneBurst(523.25, 0, 0.0, 0.12, 0.18, 'sine');
    playToneBurst(783.99, 0, 0.13, 0.22, 0.20, 'sine');
  }

  function stopAllTones() {
    if (ringInterval) {
      clearInterval(ringInterval);
      ringInterval = null;
    }
    if (ringbackInterval) {
      clearInterval(ringbackInterval);
      ringbackInterval = null;
    }
  }

  // Real-time Hann-windowed overlap-add pitch shifter buffer for ScriptProcessor
  function makeWaveShaperCurve(drive) {
    var k = drive * 35;
    var n = 256;
    var curve = new Float32Array(n);
    for (var i = 0; i < n; i++) {
      var x = (i * 2) / n - 1;
      curve[i] = k <= 0.01 ? x : ((1 + k) * x) / (1 + k * Math.abs(x));
    }
    return curve;
  }

  function attachVoiceChanger(jsStream, onPcm16Base64) {
    var c = ensureCtx();
    if (!c || !jsStream) return false;
    try {
      detachVoiceChanger();
      var audioTracks = jsStream.getAudioTracks();
      if (!audioTracks || audioTracks.length === 0) return false;

      var sourceStream = new MediaStream([audioTracks[0]]);
      var source = c.createMediaStreamSource(sourceStream);
      var dest = c.createMediaStreamDestination();

      // Capture clean PCM16 16kHz mono + perform real-time overlap-add pitch shift
      var proc = c.createScriptProcessor(2048, 1, 1);
      var ringOsc = c.createOscillator();
      var ringDepth = c.createGain();
      var dryGain = c.createGain();
      var delayNode = c.createDelay(1.0);
      var echoFeedback = c.createGain();
      var echoOutGain = c.createGain();
      var shaper = c.createWaveShaper();

      ringOsc.type = 'sine';
      ringOsc.frequency.value = 55;
      ringDepth.gain.value = 0;

      // Overlap-add ring buffer for live pitch shift
      var ringLen = 8192;
      var inHist = new Float32Array(ringLen);
      var histPos = 0;

      // Clean 16kHz PCM accumulator for STT translation
      var sttRatio = c.sampleRate / 16000.0;
      var pcmAccum = [];
      var sttTargetSamples = 12800; // 800ms at 16kHz

      proc.onaudioprocess = function (ev) {
        var inp = ev.inputBuffer.getChannelData(0);
        var out = ev.outputBuffer.getChannelData(0);
        var len = inp.length;

        // 1) Resample clean mic input to 16kHz PCM16 for accurate AI translation
        if (onPcm16Base64) {
          for (var p = 0; p < len; p += sttRatio) {
            var idx0 = Math.floor(p);
            var s = inp[idx0] || 0;
            var int16 = Math.max(-32768, Math.min(32767, Math.round(s * 32767)));
            pcmAccum.push(int16);
          }
          if (pcmAccum.length >= sttTargetSamples) {
            var slice = pcmAccum.splice(0, sttTargetSamples);
            var u8 = new Uint8Array(slice.length * 2);
            var dv = new DataView(u8.buffer);
            var sumSq = 0;
            for (var k = 0; k < slice.length; k++) {
              dv.setInt16(k * 2, slice[k], true);
              var nrm = slice[k] / 32768.0;
              sumSq += nrm * nrm;
            }
            var rms = Math.sqrt(sumSq / slice.length);
            if (rms >= 0.008) {
              var bin = '';
              for (var b = 0; b < u8.length; b++) bin += String.fromCharCode(u8[b]);
              try { onPcm16Base64(btoa(bin)); } catch (_) {}
            }
          }
        }

        // 2) Real-Time Pitch Shift + Timbre DSP -> outgoing WebRTC track
        var semitones = activePreset.pitchSemitones || 0;
        var ringHz = activePreset.roboticRingHz || 0;
        var drive = activePreset.warmthDrive || 0;

        if (Math.abs(semitones) < 0.05 && ringHz <= 0 && drive <= 0.01) {
          out.set(inp);
          return;
        }

        for (var i = 0; i < len; i++) {
          inHist[(histPos + i) % ringLen] = inp[i];
        }

        var factor = Math.pow(2.0, semitones / 12.0);
        var grainSize = 1024;
        for (var i = 0; i < len; i++) {
          var sample;
          if (Math.abs(semitones) >= 0.05) {
            // Dual overlapping Hann grains for glitch-free continuous pitch shifting
            var ph1 = (i % grainSize) / grainSize;
            var ph2 = ((i + grainSize * 0.5) % grainSize) / grainSize;
            var w1 = 0.5 * (1 - Math.cos(2 * Math.PI * ph1));
            var w2 = 0.5 * (1 - Math.cos(2 * Math.PI * ph2));

            var off1 = Math.floor(histPos + i - (1 - ph1) * grainSize * (factor - 1));
            var off2 = Math.floor(histPos + i - (1 - ph2) * grainSize * (factor - 1));
            var s1 = inHist[((off1 % ringLen) + ringLen) % ringLen];
            var s2 = inHist[((off2 % ringLen) + ringLen) % ringLen];
            sample = s1 * w1 + s2 * w2;
          } else {
            sample = inp[i];
          }

          if (drive > 0.01) {
            var d = 1 + drive * 2.2;
            sample = (sample * d) / (1 + drive * Math.abs(sample));
          }
          if (ringHz > 0) {
            var t = (histPos + i) / c.sampleRate;
            sample = sample * (0.42 + 0.58 * Math.sin(2 * Math.PI * ringHz * t));
          }
          out[i] = Math.max(-1.0, Math.min(1.0, sample));
        }
        histPos = (histPos + len) % ringLen;
      };

      shaper.curve = makeWaveShaperCurve(activePreset.warmthDrive || 0);
      delayNode.delayTime.value = Math.max(0.02, (activePreset.echoDelayMs || 95) / 1000.0);
      echoFeedback.gain.value = Math.min(0.45, (activePreset.echoMix || 0) * 0.45);
      echoOutGain.gain.value = activePreset.echoMix || 0;
      dryGain.gain.value = 1.0;

      source.connect(proc);
      proc.connect(shaper);
      shaper.connect(dryGain);
      dryGain.connect(dest);

      shaper.connect(delayNode);
      delayNode.connect(echoFeedback);
      echoFeedback.connect(delayNode);
      delayNode.connect(echoOutGain);
      echoOutGain.connect(dest);

      ringOsc.connect(ringDepth);
      ringOsc.start();

      var processedTrack = dest.stream.getAudioTracks()[0];
      if (processedTrack) {
        jsStream.removeTrack(audioTracks[0]);
        jsStream.addTrack(processedTrack);
      }

      dspNodes = {
        origTrack: audioTracks[0],
        processedTrack: processedTrack,
        jsStream: jsStream,
        source: source,
        proc: proc,
        shaper: shaper,
        delayNode: delayNode,
        echoFeedback: echoFeedback,
        echoOutGain: echoOutGain,
        ringOsc: ringOsc
      };
      return true;
    } catch (e) {
      return false;
    }
  }

  function setVoicePreset(preset) {
    if (!preset) return;
    activePreset = preset;
    if (dspNodes && ctx) {
      try {
        dspNodes.shaper.curve = makeWaveShaperCurve(preset.warmthDrive || 0);
        dspNodes.delayNode.delayTime.value = Math.max(0.02, (preset.echoDelayMs || 95) / 1000.0);
        dspNodes.echoFeedback.gain.value = Math.min(0.45, (preset.echoMix || 0) * 0.45);
        dspNodes.echoOutGain.gain.value = preset.echoMix || 0;
      } catch (_) {}
    }
  }

  function detachVoiceChanger() {
    if (!dspNodes) return;
    try {
      dspNodes.proc.onaudioprocess = null;
      dspNodes.source.disconnect();
      dspNodes.proc.disconnect();
      dspNodes.ringOsc.stop();
    } catch (_) {}
    dspNodes = null;
  }

  // Decode Base64 WAV/MP3 and play with true pitch detune + echo
  function playAudioBase64WithEffect(base64, preset, onComplete) {
    var c = ensureCtx();
    if (!c || !base64) {
      if (onComplete) onComplete();
      return false;
    }
    try {
      var binStr = atob(base64);
      var bytes = new Uint8Array(binStr.length);
      for (var i = 0; i < binStr.length; i++) bytes[i] = binStr.charCodeAt(i);
      c.decodeAudioData(
        bytes.buffer.slice(0),
        function (buffer) {
          try {
            var src = c.createBufferSource();
            src.buffer = buffer;
            var p = preset || activePreset;
            if (p && p.playbackRate) {
              src.playbackRate.value = Math.max(0.5, Math.min(2.0, p.playbackRate));
            }
            if (p && p.pitchSemitones && 'detune' in src) {
              src.detune.value = p.pitchSemitones * 100.0;
            }
            src.connect(c.destination);
            src.onended = function () { if (onComplete) onComplete(); };
            src.start(0);
          } catch (_) {
            if (onComplete) onComplete();
          }
        },
        function () {
          if (onComplete) onComplete();
        }
      );
      return true;
    } catch (_) {
      if (onComplete) onComplete();
      return false;
    }
  }

  // Browser Web Speech Synthesis for multi-country conference translation
  function speakText(text, langCode, pitch, rate) {
    if (!text || typeof window === 'undefined' || !('speechSynthesis' in window)) {
      return false;
    }
    try {
      var synth = window.speechSynthesis;
      synth.cancel();
      var utter = new SpeechSynthesisUtterance(text);
      utter.lang = langCode || 'en-US';
      utter.pitch = Math.max(0.4, Math.min(2.0, pitch || 1.0));
      utter.rate = Math.max(0.6, Math.min(1.8, rate || 1.0));
      synth.speak(utter);
      return true;
    } catch (_) {
      return false;
    }
  }

  // Browser file picker -> data URI for fresh real photo/video uploads on Web
  function pickMediaFile(accept, callback) {
    try {
      var input = document.createElement('input');
      input.type = 'file';
      input.accept = accept || 'image/*,video/*';
      input.onchange = function () {
        var file = input.files && input.files[0];
        if (!file) {
          callback(null);
          return;
        }
        if (file.size <= 12 * 1024 * 1024) {
          var reader = new FileReader();
          reader.onload = function () {
            callback({
              name: file.name,
              type: file.type,
              size: file.size,
              dataUrl: reader.result
            });
          };
          reader.onerror = function () { callback(null); };
          reader.readAsDataURL(file);
        } else {
          var objUrl = URL.createObjectURL(file);
          callback({
            name: file.name,
            type: file.type,
            size: file.size,
            dataUrl: objUrl
          });
        }
      };
      input.click();
    } catch (_) {
      callback(null);
    }
  }

  // Cross-tab BroadcastChannel for Web offline MeshConnect testing & local relay
  var meshChannel = null;
  function initMeshChannel(onMessage) {
    if (typeof BroadcastChannel === 'undefined') return false;
    try {
      if (meshChannel) meshChannel.close();
      meshChannel = new BroadcastChannel('skayhigh_mesh_offline_v1');
      meshChannel.onmessage = function (ev) {
        if (onMessage && ev.data) {
          try { onMessage(JSON.stringify(ev.data)); } catch (_) {}
        }
      };
      return true;
    } catch (_) {
      return false;
    }
  }

  function postMeshMessage(jsonPayload) {
    if (!meshChannel) return false;
    try {
      meshChannel.postMessage(JSON.parse(jsonPayload));
      return true;
    } catch (_) {
      return false;
    }
  }

  // Browser Web SpeechRecognition for hands-free multi-country conference speech capture
  var activeSpeechRec = null;
  function startSpeechRecognition(langCode, onTranscript, onStatus) {
    if (typeof window === 'undefined') return false;
    var SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SR) {
      if (onStatus) onStatus('unsupported');
      return false;
    }
    try {
      stopSpeechRecognition();
      var rec = new SR();
      rec.lang = langCode || 'bn-BD';
      rec.continuous = true;
      rec.interimResults = false;
      rec.onresult = function (event) {
        if (!event || !event.results) return;
        for (var i = event.resultIndex; i < event.results.length; i++) {
          var res = event.results[i];
          if (res && res.isFinal && res[0] && res[0].transcript) {
            var text = String(res[0].transcript).trim();
            if (text && onTranscript) onTranscript(text);
          }
        }
      };
      rec.onerror = function (ev) {
        if (onStatus) onStatus('error:' + (ev && ev.error ? ev.error : 'unknown'));
      };
      rec.onend = function () {
        if (activeSpeechRec === rec) {
          try { rec.start(); } catch (_) { activeSpeechRec = null; }
        }
      };
      activeSpeechRec = rec;
      rec.start();
      if (onStatus) onStatus('listening');
      return true;
    } catch (_) {
      activeSpeechRec = null;
      if (onStatus) onStatus('error');
      return false;
    }
  }

  function stopSpeechRecognition() {
    var rec = activeSpeechRec;
    activeSpeechRec = null;
    if (rec) {
      try { rec.onend = null; rec.stop(); } catch (_) {}
    }
  }

  global.SkayHighAudio = {
    startIncomingRingtone: startIncomingRingtone,
    startOutgoingRingback: startOutgoingRingback,
    playConnectedChime: playConnectedChime,
    stopAllTones: stopAllTones,
    attachVoiceChanger: attachVoiceChanger,
    setVoicePreset: setVoicePreset,
    detachVoiceChanger: detachVoiceChanger,
    playAudioBase64WithEffect: playAudioBase64WithEffect,
    speakText: speakText,
    pickMediaFile: pickMediaFile,
    initMeshChannel: initMeshChannel,
    postMeshMessage: postMeshMessage,
    startSpeechRecognition: startSpeechRecognition,
    stopSpeechRecognition: stopSpeechRecognition
  };
})(window);
