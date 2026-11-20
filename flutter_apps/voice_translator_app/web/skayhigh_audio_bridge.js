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
  var speechPrimed = false;
  var remoteAudioMuted = false;
  var remoteAudioBlocked = false;
  var domObserverStarted = false;

  // DSP pipeline state
  var dspNodes = null;
  var pcmListener = null;

  function ensureCtx() {
    if (!AudioCtx) return null;
    if (!ctx) {
      ctx = new AudioCtx();
      try {
        ctx.onstatechange = function () {
          if (ctx && ctx.state === 'running') {
            unlocked = true;
            syncStreamTrackForPreset(activePreset);
            ensureRemoteAudioPlaying();
          }
        };
      } catch (_) {}
    }
    if (ctx.state === 'suspended') {
      ctx.resume().then(function () {
        if (ctx && ctx.state === 'running') {
          unlocked = true;
          syncStreamTrackForPreset(activePreset);
        }
      }).catch(function () {});
    }
    return ctx;
  }

  function isLocalAudioElement(el) {
    try {
      if (!el || !el.srcObject || typeof el.srcObject.getAudioTracks !== 'function') return false;
      if (!dspNodes) return false;
      var tracks = el.srcObject.getAudioTracks();
      for (var i = 0; i < tracks.length; i++) {
        var t = tracks[i];
        if (t && (t === dspNodes.origTrack || t === dspNodes.processedTrack)) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  function tryPlayRemoteElement(el) {
    if (!el || !el.srcObject || isLocalAudioElement(el)) return;
    try {
      el.autoplay = true;
      el.playsInline = true;
      el.muted = remoteAudioMuted;
      el.volume = remoteAudioMuted ? 0.0 : 1.0;
      if (!el.dataset.shHooked) {
        el.dataset.shHooked = '1';
        var onReady = function () { tryPlayRemoteElement(el); };
        el.addEventListener('loadedmetadata', onReady);
        el.addEventListener('canplay', onReady);
      }
      if (el.paused && !remoteAudioMuted) {
        var p = el.play();
        if (p && typeof p.then === 'function') {
          p.then(function () {
            remoteAudioBlocked = false;
          }).catch(function () {
            remoteAudioBlocked = true;
          });
        }
      } else {
        remoteAudioBlocked = false;
      }
    } catch (_) {}
  }

  function ensureRemoteAudioPlaying() {
    if (typeof document === 'undefined') return false;
    try {
      startAudioDomObserver();
      var list = document.getElementById('html_webrtc_audio_manager_list');
      var audios = list ? list.querySelectorAll('audio') : document.querySelectorAll('audio');
      for (var i = 0; i < audios.length; i++) {
        tryPlayRemoteElement(audios[i]);
      }
      if (list) {
        var extra = document.querySelectorAll('audio');
        for (var j = 0; j < extra.length; j++) {
          tryPlayRemoteElement(extra[j]);
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  function startAudioDomObserver() {
    if (domObserverStarted || typeof document === 'undefined' || typeof MutationObserver === 'undefined') return;
    if (!document.body) return;
    domObserverStarted = true;
    try {
      var obs = new MutationObserver(function (mutations) {
        for (var i = 0; i < mutations.length; i++) {
          var added = mutations[i].addedNodes;
          for (var j = 0; j < added.length; j++) {
            var n = added[j];
            if (!n || n.nodeType !== 1) continue;
            if (n.tagName === 'AUDIO' || n.id === 'html_webrtc_audio_manager_list' || (n.querySelectorAll && n.querySelectorAll('audio').length > 0)) {
              setTimeout(ensureRemoteAudioPlaying, 30);
              return;
            }
          }
        }
      });
      obs.observe(document.body, { childList: true, subtree: true });
    } catch (_) {}
  }

  function isAudioPlaybackBlocked() {
    if (remoteAudioBlocked) return true;
    if (ctx && ctx.state === 'suspended') return true;
    if (typeof document !== 'undefined') {
      try {
        var audios = document.querySelectorAll('audio');
        for (var i = 0; i < audios.length; i++) {
          var el = audios[i];
          if (el && el.srcObject && !isLocalAudioElement(el) && !remoteAudioMuted && el.paused) {
            return true;
          }
        }
      } catch (_) {}
    }
    return false;
  }

  function setRemoteAudioMuted(muted) {
    remoteAudioMuted = !!muted;
    ensureRemoteAudioPlaying();
  }

  function primeSpeechSynthesis() {
    if (speechPrimed || typeof window === 'undefined' || !('speechSynthesis' in window)) return;
    try {
      var synth = window.speechSynthesis;
      var u = new SpeechSynthesisUtterance('');
      u.volume = 0;
      synth.speak(u);
      speechPrimed = true;
    } catch (_) {}
  }

  function unlockAudio() {
    var c = ensureCtx();
    if (c && c.state === 'running') {
      unlocked = true;
    } else {
      unlocked = false;
    }
    ensureRemoteAudioPlaying();
    primeSpeechSynthesis();
  }

  if (typeof document !== 'undefined') {
    ['pointerdown', 'touchstart', 'keydown', 'click'].forEach(function (ev) {
      document.addEventListener(ev, unlockAudio, { passive: true });
    });
    startAudioDomObserver();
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

  function applyFilterPreset(filterNode, preset) {
    if (!filterNode || !ctx) return;
    try {
      var id = (preset && preset.id) || 'natural';
      if (id === 'deep_studio') {
        filterNode.type = 'lowshelf';
        filterNode.frequency.value = 260;
        filterNode.gain.value = 6.5;
      } else if (id === 'bright_high' || id === 'warm_clear') {
        filterNode.type = 'highshelf';
        filterNode.frequency.value = 2400;
        filterNode.gain.value = id === 'bright_high' ? 6.0 : 3.5;
      } else if (id === 'robotic_ai') {
        filterNode.type = 'bandpass';
        filterNode.frequency.value = 1200;
        filterNode.Q.value = 1.4;
      } else if (id === 'broadcast_pro') {
        filterNode.type = 'lowshelf';
        filterNode.frequency.value = 180;
        filterNode.gain.value = 4.5;
      } else {
        filterNode.type = 'allpass';
        filterNode.frequency.value = 1000;
        filterNode.gain.value = 0;
      }
    } catch (_) {}
  }

  function isIdentityPreset(preset) {
    if (!preset) return true;
    if (preset.id === 'normal') return true;
    return Math.abs(preset.pitchSemitones || 0) < 0.05 &&
      (preset.roboticRingHz || 0) <= 0 &&
      (preset.warmthDrive || 0) <= 0.01 &&
      (preset.echoMix || 0) <= 0.01;
  }

  function syncStreamTrackForPreset(preset) {
    if (!dspNodes || !dspNodes.jsStream || !dspNodes.origTrack || !dspNodes.processedTrack) return;
    try {
      var stream = dspNodes.jsStream;
      var ctxRunning = ctx && ctx.state === 'running';
      // Never route through Web Audio processedTrack while AudioContext is suspended (outputs silence).
      var wantProcessed = !isIdentityPreset(preset) && ctxRunning;
      var targetTrack = wantProcessed ? dspNodes.processedTrack : dspNodes.origTrack;
      var otherTrack = wantProcessed ? dspNodes.origTrack : dspNodes.processedTrack;
      var currentTracks = stream.getAudioTracks();
      if (currentTracks.indexOf(otherTrack) !== -1) {
        stream.removeTrack(otherTrack);
      }
      if (currentTracks.indexOf(targetTrack) === -1 && targetTrack.readyState !== 'ended') {
        stream.addTrack(targetTrack);
      }
    } catch (_) {}
  }

  function attachVoiceChanger(jsStream, onPcm16Base64) {
    var c = ensureCtx();
    if (!c || !jsStream) return false;
    try {
      var audioTracks = jsStream.getAudioTracks();
      if (!audioTracks || audioTracks.length === 0) return false;

      if (typeof onPcm16Base64 === 'function') {
        pcmListener = onPcm16Base64;
      }

      // Reuse active DSP pipeline seamlessly when already attached to this stream
      if (
        dspNodes &&
        dspNodes.processedTrack &&
        dspNodes.processedTrack.readyState !== 'ended' &&
        (dspNodes.jsStream === jsStream ||
          audioTracks[0] === dspNodes.processedTrack ||
          audioTracks[0] === dspNodes.origTrack)
      ) {
        syncStreamTrackForPreset(activePreset);
        return true;
      }

      var savedListener = pcmListener;
      detachVoiceChanger();
      if (typeof onPcm16Base64 === 'function') {
        pcmListener = onPcm16Base64;
      } else if (savedListener) {
        pcmListener = savedListener;
      }

      var sourceStream = new MediaStream([audioTracks[0]]);
      var source = c.createMediaStreamSource(sourceStream);
      var dest = c.createMediaStreamDestination();

      // Capture clean PCM16 16kHz mono + causal Dual Delay-Line Phasor pitch shifter
      var proc = c.createScriptProcessor(2048, 1, 1);
      var toneFilter = c.createBiquadFilter();
      var shaper = c.createWaveShaper();
      var dryGain = c.createGain();
      var delayNode = c.createDelay(1.0);
      var echoFeedback = c.createGain();
      var echoOutGain = c.createGain();
      var silentKeepalive = c.createGain();
      // Non-zero micro gain (-100 dB, inaudible) prevents Mobile Chrome from pruning onaudioprocess
      silentKeepalive.gain.value = 0.00001;

      // Continuous causal ring buffer (always written even in Original mode)
      var ringLen = 32768;
      var ringBuf = new Float32Array(ringLen);
      var writePos = 0;
      var phasor = 0.0;
      var ringPhase = 0.0;
      var windowLen = Math.max(512, Math.round(0.042 * c.sampleRate));

      function readRing(posFloat) {
        var base = Math.floor(posFloat);
        var frac = posFloat - base;
        var i0 = ((base % ringLen) + ringLen) % ringLen;
        var i1 = (i0 + 1) % ringLen;
        return ringBuf[i0] * (1.0 - frac) + ringBuf[i1] * frac;
      }

      // Clean 16kHz PCM speech-aware VAD phrase accumulator for STT & Gemini Live
      var sttRatio = c.sampleRate / 16000.0;
      var preRoll = []; // ~120ms (1920 samples) pre-roll buffer to preserve word onsets
      var utteranceAccum = [];
      var inSpeech = false;
      var silentSamples = 0;
      var speechSamples = 0;
      var speechOnsetRms = 0.0010;
      var speechContinueRms = 0.0006;
      var minSpeechSamples = 2400; // 150ms min phrase for crisp mobile speech detection
      var silenceFlushSamples = 2400; // ~150ms trailing silence (instant streaming)
      var maxPhraseSamples = 12000; // 750ms max phrase window (~24KB PCM16)

      proc.onaudioprocess = function (ev) {
        var inp = ev.inputBuffer.getChannelData(0);
        var out = ev.outputBuffer.getChannelData(0);
        var len = inp.length;

        // 1) Resample clean mic input to 16kHz PCM16 for accurate AI translation
        if (pcmListener) {
          var block = [];
          var blockSumSq = 0;
          for (var p = 0; p < len; p += sttRatio) {
            var idx0 = Math.floor(p);
            var s = inp[idx0] || 0;
            var int16 = Math.max(-32768, Math.min(32767, Math.round(s * 32767)));
            block.push(int16);
            var nrm = int16 / 32768.0;
            blockSumSq += nrm * nrm;
          }
          var blockRms = block.length > 0 ? Math.sqrt(blockSumSq / block.length) : 0;

          if (blockRms >= (inSpeech ? speechContinueRms : speechOnsetRms)) {
            if (!inSpeech) {
              inSpeech = true;
              silentSamples = 0;
              speechSamples = 0;
              utteranceAccum = preRoll.slice();
              preRoll = [];
            }
            for (var bi = 0; bi < block.length; bi++) utteranceAccum.push(block[bi]);
            speechSamples += block.length;
            silentSamples = 0;
          } else {
            if (inSpeech) {
              for (var bi = 0; bi < block.length; bi++) utteranceAccum.push(block[bi]);
              silentSamples += block.length;
            } else {
              for (var bi = 0; bi < block.length; bi++) preRoll.push(block[bi]);
              if (preRoll.length > 1920) preRoll.splice(0, preRoll.length - 1920);
            }
          }

          var shouldFlush = inSpeech && (
            (silentSamples >= silenceFlushSamples && speechSamples >= minSpeechSamples) ||
            (utteranceAccum.length >= maxPhraseSamples)
          );

          if (shouldFlush) {
            var u8 = new Uint8Array(utteranceAccum.length * 2);
            var dv = new DataView(u8.buffer);
            for (var k = 0; k < utteranceAccum.length; k++) {
              dv.setInt16(k * 2, utteranceAccum[k], true);
            }
            var bin = '';
            var chunkSize = 8192;
            for (var ci = 0; ci < u8.length; ci += chunkSize) {
              bin += String.fromCharCode.apply(null, u8.subarray(ci, Math.min(ci + chunkSize, u8.length)));
            }
            try { pcmListener(btoa(bin)); } catch (_) {}

            inSpeech = false;
            utteranceAccum = [];
            silentSamples = 0;
            speechSamples = 0;
            preRoll = [];
          } else if (inSpeech && silentSamples >= silenceFlushSamples && speechSamples < minSpeechSamples) {
            // Discard short click/noise
            inSpeech = false;
            utteranceAccum = [];
            silentSamples = 0;
            speechSamples = 0;
          }
        }

        // 2) Continuous causal pitch shift + timbre DSP -> outgoing WebRTC track
        var semitones = activePreset.pitchSemitones || 0;
        var ringHz = activePreset.roboticRingHz || 0;
        var drive = activePreset.warmthDrive || 0;
        var isBypass = Math.abs(semitones) < 0.05 && ringHz <= 0 && drive <= 0.01;

        var factor = Math.pow(2.0, semitones / 12.0);
        var phasorInc = (1.0 - factor) / windowLen;
        var ringInc = (2.0 * Math.PI * ringHz) / c.sampleRate;

        for (var i = 0; i < len; i++) {
          var dry = inp[i];
          ringBuf[writePos] = dry;

          if (isBypass) {
            out[i] = dry;
            writePos = (writePos + 1) % ringLen;
            continue;
          }

          var sample = dry;
          if (Math.abs(semitones) >= 0.05) {
            var p1 = phasor;
            var p2 = p1 >= 0.5 ? p1 - 0.5 : p1 + 0.5;
            var d1 = 64.0 + p1 * windowLen;
            var d2 = 64.0 + p2 * windowLen;
            var s1 = readRing(writePos - d1);
            var s2 = readRing(writePos - d2);
            var w1 = 0.5 * (1.0 - Math.cos(2.0 * Math.PI * p1));
            var w2 = 1.0 - w1;
            sample = s1 * w1 + s2 * w2;
            phasor += phasorInc;
            if (phasor >= 1.0) phasor -= 1.0;
            else if (phasor < 0.0) phasor += 1.0;
          }

          if (drive > 0.01) {
            var drv = 1.0 + drive * 2.2;
            sample = (sample * drv) / (1.0 + drive * Math.abs(sample));
          }
          if (ringHz > 0) {
            sample = sample * (0.42 + 0.58 * Math.sin(ringPhase));
            ringPhase += ringInc;
            if (ringPhase > 6.283185307179586) ringPhase -= 6.283185307179586;
          }
          out[i] = Math.max(-1.0, Math.min(1.0, sample));
          writePos = (writePos + 1) % ringLen;
        }
      };

      applyFilterPreset(toneFilter, activePreset);
      shaper.curve = makeWaveShaperCurve(activePreset.warmthDrive || 0);
      delayNode.delayTime.value = Math.max(0.02, (activePreset.echoDelayMs || 95) / 1000.0);
      echoFeedback.gain.value = Math.min(0.45, (activePreset.echoMix || 0) * 0.45);
      echoOutGain.gain.value = activePreset.echoMix || 0;
      dryGain.gain.value = 1.0;

      source.connect(proc);
      proc.connect(toneFilter);
      toneFilter.connect(shaper);
      shaper.connect(dryGain);
      dryGain.connect(dest);

      shaper.connect(delayNode);
      delayNode.connect(echoFeedback);
      echoFeedback.connect(delayNode);
      delayNode.connect(echoOutGain);
      echoOutGain.connect(dest);

      // Keepalive sink ensures Chrome runs onaudioprocess continuously even without audible local sidetone
      dryGain.connect(silentKeepalive);
      silentKeepalive.connect(c.destination);

      var processedTrack = dest.stream.getAudioTracks()[0];
      dspNodes = {
        origTrack: audioTracks[0],
        processedTrack: processedTrack,
        jsStream: jsStream,
        source: source,
        proc: proc,
        toneFilter: toneFilter,
        shaper: shaper,
        delayNode: delayNode,
        echoFeedback: echoFeedback,
        echoOutGain: echoOutGain,
        silentKeepalive: silentKeepalive
      };
      syncStreamTrackForPreset(activePreset);
      return true;
    } catch (e) {
      return false;
    }
  }

  function getProcessedAudioTrack() {
    return dspNodes && dspNodes.processedTrack ? dspNodes.processedTrack : null;
  }

  function setVoicePreset(preset) {
    if (!preset) return;
    activePreset = preset;
    var c = ensureCtx();
    if (dspNodes && c) {
      try {
        applyFilterPreset(dspNodes.toneFilter, preset);
        dspNodes.shaper.curve = makeWaveShaperCurve(preset.warmthDrive || 0);
        dspNodes.delayNode.delayTime.value = Math.max(0.02, (preset.echoDelayMs || 95) / 1000.0);
        dspNodes.echoFeedback.gain.value = Math.min(0.45, (preset.echoMix || 0) * 0.45);
        dspNodes.echoOutGain.gain.value = preset.echoMix || 0;
        syncStreamTrackForPreset(preset);
      } catch (_) {}
    }
  }

  function detachVoiceChanger() {
    if (!dspNodes) return;
    try {
      dspNodes.proc.onaudioprocess = null;
      if (dspNodes.jsStream && dspNodes.origTrack) {
        try {
          if (dspNodes.processedTrack) dspNodes.jsStream.removeTrack(dspNodes.processedTrack);
          var hasOrig = dspNodes.jsStream.getAudioTracks().some(function (t) { return t === dspNodes.origTrack; });
          if (!hasOrig && dspNodes.origTrack.readyState !== 'ended') {
            dspNodes.jsStream.addTrack(dspNodes.origTrack);
          }
        } catch (_) {}
      }
      dspNodes.source.disconnect();
      dspNodes.proc.disconnect();
      if (dspNodes.silentKeepalive) dspNodes.silentKeepalive.disconnect();
    } catch (_) {}
    dspNodes = null;
    pcmListener = null;
  }

  // Decode Base64 WAV/MP3 and play with true pitch detune + timbre filter + warmth + echo + robot synth
  function playAudioBase64WithEffect(base64, preset, onComplete) {
    var c = ensureCtx();
    if (!c || !base64) {
      if (onComplete) onComplete();
      return false;
    }
    try {
      if (c.state === 'suspended') {
        try { c.resume(); } catch (_) {}
      }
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
            var semitones = (p && p.pitchSemitones) || 0;
            if ('detune' in src) {
              src.detune.value = semitones * 100.0;
              src.playbackRate.value = 1.0;
            } else if (semitones !== 0) {
              src.playbackRate.value = Math.max(0.5, Math.min(2.0, Math.pow(2.0, semitones / 12.0)));
            }

            var toneFilter = c.createBiquadFilter();
            applyFilterPreset(toneFilter, p);
            var shaper = c.createWaveShaper();
            shaper.curve = makeWaveShaperCurve((p && p.warmthDrive) || 0);
            var outGain = c.createGain();
            outGain.gain.value = 1.0;

            var ringOsc = null;
            if (p && p.roboticRingHz && p.roboticRingHz > 0) {
              var ringMod = c.createGain();
              ringMod.gain.value = 0.5;
              ringOsc = c.createOscillator();
              ringOsc.type = 'sine';
              ringOsc.frequency.value = p.roboticRingHz;
              var ringAmp = c.createGain();
              ringAmp.gain.value = 0.5;
              ringOsc.connect(ringAmp);
              ringAmp.connect(ringMod.gain);
              src.connect(toneFilter);
              toneFilter.connect(shaper);
              shaper.connect(ringMod);
              ringMod.connect(outGain);
              ringOsc.start(0);
            } else {
              src.connect(toneFilter);
              toneFilter.connect(shaper);
              shaper.connect(outGain);
            }

            outGain.connect(c.destination);

            if (p && p.echoMix && p.echoMix > 0.01) {
              var dNode = c.createDelay(1.0);
              dNode.delayTime.value = Math.max(0.02, (p.echoDelayMs || 95) / 1000.0);
              var fb = c.createGain();
              fb.gain.value = Math.min(0.45, p.echoMix * 0.45);
              var echoWet = c.createGain();
              echoWet.gain.value = p.echoMix;
              outGain.connect(dNode);
              dNode.connect(fb);
              fb.connect(dNode);
              dNode.connect(echoWet);
              echoWet.connect(c.destination);
            }

            src.onended = function () {
              if (ringOsc) { try { ringOsc.stop(); } catch (_) {} }
              if (onComplete) onComplete();
            };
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
  var activeSpeakTimer = null;
  function speakText(text, langCode, pitch, rate) {
    if (!text || typeof window === 'undefined' || !('speechSynthesis' in window)) {
      return false;
    }
    try {
      var synth = window.speechSynthesis;
      if (synth.paused) {
        try { synth.resume(); } catch (_) {}
      }
      var targetLang = (langCode || 'en-US').replace('_', '-');
      var basePrefix = targetLang.split('-')[0].toLowerCase();

      var doSpeak = function () {
        try {
          var utter = new SpeechSynthesisUtterance(text);
          utter.lang = targetLang;
          utter.volume = 1.0;
          utter.pitch = Math.max(0.4, Math.min(2.0, pitch || 1.0));
          utter.rate = Math.max(0.6, Math.min(1.8, rate || 1.0));
          if (typeof synth.getVoices === 'function') {
            var voices = synth.getVoices() || [];
            var exact = null;
            var prefixMatch = null;
            for (var i = 0; i < voices.length; i++) {
              var vLang = (voices[i].lang || '').replace('_', '-').toLowerCase();
              if (vLang === targetLang.toLowerCase()) { exact = voices[i]; break; }
              if (!prefixMatch && vLang.indexOf(basePrefix) === 0) prefixMatch = voices[i];
            }
            if (exact) utter.voice = exact;
            else if (prefixMatch) utter.voice = prefixMatch;
          }
          synth.speak(utter);
        } catch (_) {}
      };

      if (activeSpeakTimer) {
        clearTimeout(activeSpeakTimer);
        activeSpeakTimer = null;
      }
      if (synth.speaking || synth.pending) {
        synth.cancel();
        // Chromium/Android Chrome drops utterances if speak() is called synchronously after cancel()
        activeSpeakTimer = setTimeout(doSpeak, 45);
      } else {
        doSpeak();
      }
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

  function toggleFullscreen() {
    if (typeof document === 'undefined') return false;
    try {
      var fsEl = document.fullscreenElement || document.webkitFullscreenElement;
      if (!fsEl) {
        var el = document.documentElement;
        var req = el.requestFullscreen || el.webkitRequestFullscreen;
        if (req) {
          var p = req.call(el);
          if (p && typeof p.catch === 'function') p.catch(function () {});
          return true;
        }
        return false;
      } else {
        var exit = document.exitFullscreen || document.webkitExitFullscreen;
        if (exit) {
          var ep = exit.call(document);
          if (ep && typeof ep.catch === 'function') ep.catch(function () {});
        }
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  // Browser file picker -> upload via multipart FormData to API (handles large photos & videos)
  function pickAndUploadMediaFile(accept, uploadUrl, token, callback) {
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
        var formData = new FormData();
        formData.append('file', file, file.name || 'media');
        var headers = {};
        if (token) {
          headers['Authorization'] = 'Bearer ' + token;
        }
        fetch(uploadUrl, {
          method: 'POST',
          headers: headers,
          body: formData
        })
          .then(function (resp) {
            if (!resp.ok) throw new Error('HTTP ' + resp.status);
            return resp.json();
          })
          .then(function (data) {
            if (data && data.url) {
              callback({
                name: file.name,
                type: file.type,
                size: file.size,
                dataUrl: data.url
              });
            } else {
              callback(null);
            }
          })
          .catch(function () {
            // Fallback to dataUrl only for small images <= 1.5MB
            if (file.type && file.type.indexOf('image/') === 0 && file.size <= 1536 * 1024) {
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
              callback(null);
            }
          });
      };
      input.click();
    } catch (_) {
      callback(null);
    }
  }

  function installAutoResumeHooks() {
    if (global.__skayhighAutoResumeInstalled) return;
    global.__skayhighAutoResumeInstalled = true;
    var resumeHandler = function () {
      try {
        if (ctx && ctx.state === 'suspended') {
          ensureCtx();
        }
        ensureRemoteAudioPlaying();
      } catch (_) {}
    };
    ['pointerdown', 'touchstart', 'click', 'keydown'].forEach(function (evt) {
      global.addEventListener(evt, resumeHandler, { passive: true, capture: true });
    });
    if (typeof document !== 'undefined') {
      document.addEventListener('visibilitychange', function () {
        if (!document.hidden) resumeHandler();
      });
    }
  }
  installAutoResumeHooks();

  global.SkayHighAudio = {
    resumeAudioContext: ensureCtx,
    ensureRemoteAudioPlaying: ensureRemoteAudioPlaying,
    isAudioPlaybackBlocked: isAudioPlaybackBlocked,
    setRemoteAudioMuted: setRemoteAudioMuted,
    startIncomingRingtone: startIncomingRingtone,
    startOutgoingRingback: startOutgoingRingback,
    playConnectedChime: playConnectedChime,
    stopAllTones: stopAllTones,
    attachVoiceChanger: attachVoiceChanger,
    getProcessedAudioTrack: getProcessedAudioTrack,
    setVoicePreset: setVoicePreset,
    detachVoiceChanger: detachVoiceChanger,
    playAudioBase64WithEffect: playAudioBase64WithEffect,
    speakText: speakText,
    pickMediaFile: pickMediaFile,
    pickAndUploadMediaFile: pickAndUploadMediaFile,
    initMeshChannel: initMeshChannel,
    postMeshMessage: postMeshMessage,
    startSpeechRecognition: startSpeechRecognition,
    stopSpeechRecognition: stopSpeechRecognition,
    toggleFullscreen: toggleFullscreen
  };
})(window);
