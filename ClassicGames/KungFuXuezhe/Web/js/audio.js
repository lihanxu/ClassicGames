/* 功夫学家 Demo 音频占位。编号按前置《04-动画与音效配音清单》。
   成曲到位后，把同名文件放到 assets/audio/（如 BG-01.ogg、SX-01.ogg）即可替换。 */
(function (global) {
  const filesTried = {};
  const fileBuf = {};
  let ctx, master, bgmGain, sfxGain, duckGain;
  let bgmId = null;
  let bgmNodes = [];
  let bgmTimer = 0;
  let wantedBgm = null;
  let ducked = false;
  let unlocked = false;

  function ac() {
    if (!ctx) {
      const AC = global.AudioContext || global.webkitAudioContext;
      if (!AC) return null;
      ctx = new AC();
      master = ctx.createGain();
      master.gain.value = 0.72;
      master.connect(ctx.destination);
      duckGain = ctx.createGain();
      duckGain.gain.value = 1;
      bgmGain = ctx.createGain();
      bgmGain.gain.value = 0.32;
      bgmGain.connect(duckGain);
      duckGain.connect(master);
      sfxGain = ctx.createGain();
      sfxGain.gain.value = 0.62;
      sfxGain.connect(master);
    }
    return ctx;
  }

  function unlock() {
    const c = ac();
    if (!c) return;
    if (c.state === "suspended") c.resume();
    unlocked = true;
    if (wantedBgm && wantedBgm !== bgmId) startBgm(wantedBgm);
  }

  ["pointerdown", "keydown", "touchstart"].forEach((ev) => {
    document.addEventListener(ev, unlock, { capture: true });
  });

  function envGain(amp, a, d, now) {
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, now);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0002, amp), now + a);
    g.gain.exponentialRampToValueAtTime(0.0001, now + d);
    return g;
  }

  function osc(type, freq, amp, a, d, dest, now, slide) {
    const o = ctx.createOscillator();
    o.type = type;
    o.frequency.setValueAtTime(freq, now);
    if (slide) o.frequency.exponentialRampToValueAtTime(slide, now + d);
    const g = envGain(amp, a, d, now);
    o.connect(g);
    g.connect(dest || sfxGain);
    o.start(now);
    o.stop(now + d + 0.02);
    return o;
  }

  function noise(amp, a, d, hpHz, lpHz, dest, now) {
    const len = Math.max(1, Math.floor((d + 0.05) * ctx.sampleRate));
    const buf = ctx.createBuffer(1, len, ctx.sampleRate);
    const data = buf.getChannelData(0);
    for (let i = 0; i < len; i++) data[i] = Math.random() * 2 - 1;
    const src = ctx.createBufferSource();
    src.buffer = buf;
    let node = src;
    if (hpHz) {
      const hp = ctx.createBiquadFilter();
      hp.type = "highpass";
      hp.frequency.value = hpHz;
      node.connect(hp);
      node = hp;
    }
    if (lpHz) {
      const lp = ctx.createBiquadFilter();
      lp.type = "lowpass";
      lp.frequency.value = lpHz;
      node.connect(lp);
      node = lp;
    }
    const g = envGain(amp, a, d, now);
    node.connect(g);
    g.connect(dest || sfxGain);
    src.start(now);
    src.stop(now + d + 0.02);
  }

  const synthSfx = {
    "SX-01": (t) => { osc("sine", 880, 0.18, 0.005, 0.07, sfxGain, t); osc("triangle", 1320, 0.06, 0.005, 0.05, sfxGain, t); },
    "SX-02": (t) => { osc("sine", 523.25, 0.22, 0.01, 0.22, sfxGain, t); osc("sine", 783.99, 0.18, 0.01, 0.28, sfxGain, t + 0.05); osc("sine", 1046.5, 0.12, 0.01, 0.32, sfxGain, t + 0.1); },
    "SX-03": (t) => { osc("triangle", 220, 0.2, 0.01, 0.22, sfxGain, t, 164); osc("sine", 164, 0.1, 0.01, 0.28, sfxGain, t); },
    "SX-04": (t) => {
      noise(0.1, 0.02, 0.35, 600, 2400, sfxGain, t);
      osc("sine", 392, 0.16, 0.02, 0.35, sfxGain, t);
      osc("sine", 587.33, 0.16, 0.02, 0.45, sfxGain, t + 0.06);
      osc("sine", 880, 0.12, 0.02, 0.55, sfxGain, t + 0.14);
      osc("triangle", 1174, 0.08, 0.02, 0.5, sfxGain, t + 0.2);
    },
    "SX-05": (t) => {
      synthSfx["SX-04"](t);
      osc("sine", 1318.5, 0.12, 0.01, 0.4, sfxGain, t + 0.08);
      osc("sine", 1568, 0.1, 0.01, 0.5, sfxGain, t + 0.16);
    },
    "SX-06": (t) => { synthSfx["SX-05"](t); osc("sine", 196, 0.14, 0.02, 0.7, sfxGain, t); },
    "SX-07": (t) => { osc("sine", 698.46, 0.1, 0.01, 0.18, sfxGain, t); },
    "SX-08": (t) => { noise(0.08, 0.005, 0.12, 200, 900, sfxGain, t); osc("sine", 196, 0.16, 0.005, 0.2, sfxGain, t, 110); },
    "SX-09": (t) => { [392, 494, 587, 659, 784].forEach((f, i) => osc("sine", f, 0.12, 0.01, 0.28, sfxGain, t + i * 0.07)); },
    "SX-10": (t) => { [329.63, 392, 523.25].forEach((f, i) => osc("sine", f, 0.14, 0.01, 0.32, sfxGain, t + i * 0.09)); },
    "SX-11": (t) => { osc("sine", 329.63, 0.1, 0.02, 0.35, sfxGain, t); },
    "SX-12": (t) => { noise(0.1, 0.005, 0.12, 800, 4000, sfxGain, t); osc("triangle", 740, 0.08, 0.005, 0.1, sfxGain, t); },
    "SX-13": (t) => { osc("sine", 660, 0.1, 0.005, 0.08, sfxGain, t); osc("sine", 440, 0.08, 0.005, 0.1, sfxGain, t + 0.07); },
    "SX-14": (t) => { noise(0.12, 0.01, 0.28, 120, 800, sfxGain, t); osc("triangle", 140, 0.18, 0.01, 0.32, sfxGain, t); osc("sine", 90, 0.12, 0.01, 0.4, sfxGain, t); },
    "SX-15": (t) => { osc("sine", 523.25, 0.14, 0.01, 0.16, sfxGain, t); osc("sine", 659.25, 0.12, 0.01, 0.2, sfxGain, t + 0.06); },
    "SX-16": (t) => { osc("sine", 196, 0.12, 0.01, 0.18, sfxGain, t, 160); },
    "SX-17": (t) => { osc("sine", 440, 0.12, 0.01, 0.16, sfxGain, t); osc("sine", 330, 0.1, 0.01, 0.2, sfxGain, t + 0.07); },
    "SX-18": (t) => { noise(0.06, 0.01, 0.18, 600, 2800, sfxGain, t); osc("sine", 392, 0.12, 0.01, 0.28, sfxGain, t); osc("sine", 584, 0.1, 0.01, 0.32, sfxGain, t + 0.08); },
    "SX-19": (t) => { osc("sine", 988, 0.1, 0.005, 0.16, sfxGain, t); osc("sine", 1318, 0.08, 0.005, 0.2, sfxGain, t + 0.05); },
    "SX-20": (t) => { osc("sine", 523, 0.12, 0.02, 0.4, sfxGain, t); osc("triangle", 784, 0.1, 0.02, 0.5, sfxGain, t + 0.08); osc("sine", 1046, 0.08, 0.02, 0.55, sfxGain, t + 0.16); },
    "SX-21": (t) => { noise(0.08, 0.005, 0.12, 700, 2600, sfxGain, t); osc("sine", 420, 0.1, 0.005, 0.14, sfxGain, t, 680); },
    "SX-22": (t) => { osc("sine", 140, 0.2, 0.005, 0.1, sfxGain, t); noise(0.06, 0.003, 0.08, 80, 600, sfxGain, t); },
    "SX-step-dirt": (t) => { noise(0.045, 0.002, 0.06, 200, 1400, sfxGain, t); osc("sine", 180, 0.05, 0.002, 0.06, sfxGain, t); },
    "SX-step-frost": (t) => { noise(0.035, 0.002, 0.05, 800, 3200, sfxGain, t); osc("sine", 520, 0.035, 0.002, 0.07, sfxGain, t, 380); },
    "SX-step-wood": (t) => { osc("triangle", 210, 0.07, 0.002, 0.07, sfxGain, t); noise(0.03, 0.002, 0.05, 150, 900, sfxGain, t); },
  };

  function playFile(id) {
    const buf = fileBuf[id];
    if (!buf) return false;
    const src = ctx.createBufferSource();
    src.buffer = buf;
    const g = ctx.createGain();
    g.gain.value = id.indexOf("BG") === 0 ? 1 : 1;
    src.connect(g);
    g.connect(id.indexOf("BG") === 0 ? bgmGain : sfxGain);
    src.start();
    if (id.indexOf("BG") === 0) {
      src.loop = true;
      bgmNodes.push(src, g);
    }
    return true;
  }

  function tryFetch(id) {
    if (filesTried[id]) return;
    filesTried[id] = true;
    fetch("assets/audio/" + id + ".ogg").then((r) => {
      if (!r.ok) return null;
      return r.arrayBuffer();
    }).then((ab) => {
      if (!ab || !ctx) return;
      return ctx.decodeAudioData(ab.slice(0));
    }).then((buf) => {
      if (!buf) return;
      fileBuf[id] = buf;
      if (id === wantedBgm && bgmId !== id) startBgm(id);
    }).catch(() => {});
  }

  const BEDS = {
    "BG-01": { drone: [196, 293.66], scale: [261.63, 293.66, 329.63, 392, 440, 523.25], step: 2.1, amp: 0.11, cut: 1400, wave: "sine", fifth: true },
    "BG-02": { drone: [174.61, 261.63], scale: [261.63, 329.63, 392, 440, 523.25, 587.33], step: 2.4, amp: 0.1, cut: 1800, wave: "sine", fifth: true },
    "BG-03": { drone: [146.83, 220], scale: [220, 261.63, 329.63, 392, 440], step: 2.8, amp: 0.08, cut: 1100, wave: "sine", fifth: false },
    "BG-04": { drone: [146.83, 220], scale: [220, 261.63, 293.66, 349.23, 392, 440], step: 2.6, amp: 0.09, cut: 1000, wave: "triangle", fifth: true },
    "BG-05": { drone: [196, 246.94], scale: [293.66, 329.63, 392, 440, 493.88, 587.33], step: 2.0, amp: 0.1, cut: 1900, wave: "sine", fifth: true },
    "BG-06": { drone: [130.81, 196], scale: [196, 233.08, 261.63, 311.13, 349.23, 392], step: 1.35, amp: 0.12, cut: 1300, wave: "triangle", fifth: true, pulse: true },
    "BG-07": { drone: [174.61, 261.63], scale: [261.63, 329.63, 392, 523.25], step: 3.0, amp: 0.07, cut: 1200, wave: "sine", fifth: true },
  };

  function stopBgm(fade) {
    if (!ctx) return;
    const now = ctx.currentTime;
    bgmNodes.forEach((n) => {
      try {
        if (n.gain) {
          n.gain.cancelScheduledValues(now);
          n.gain.setValueAtTime(n.gain.value, now);
          n.gain.linearRampToValueAtTime(0.0001, now + fade);
        } else if (n.stop) n.stop(now + fade + 0.02);
      } catch (_) {}
    });
    const old = bgmNodes;
    setTimeout(() => {
      old.forEach((n) => { try { if (n.stop) n.stop(); if (n.disconnect) n.disconnect(); } catch (_) {} });
    }, (fade + 0.08) * 1000);
    bgmNodes = [];
    if (bgmTimer) { clearInterval(bgmTimer); bgmTimer = 0; }
    bgmId = null;
  }

  function startProcedural(id) {
    const bed = BEDS[id];
    if (!bed) return;
    const now = ctx.currentTime;
    const root = ctx.createGain();
    root.gain.setValueAtTime(0.0001, now);
    root.gain.linearRampToValueAtTime(1, now + 0.7);
    const flt = ctx.createBiquadFilter();
    flt.type = "lowpass";
    flt.frequency.value = bed.cut;
    flt.Q.value = 0.7;
    flt.connect(root);
    root.connect(bgmGain);
    bgmNodes.push(root, flt);

    bed.drone.forEach((f, i) => {
      const o = ctx.createOscillator();
      o.type = "sine";
      o.frequency.value = f;
      const g = ctx.createGain();
      g.gain.value = i === 0 ? 0.22 : 0.12;
      const lfo = ctx.createOscillator();
      const lg = ctx.createGain();
      lfo.frequency.value = 0.07 + i * 0.03;
      lg.gain.value = f * 0.004;
      lfo.connect(lg);
      lg.connect(o.frequency);
      o.connect(g);
      g.connect(flt);
      o.start();
      lfo.start();
      bgmNodes.push(o, g, lfo, lg);
    });

    if (bed.fifth) {
      const o = ctx.createOscillator();
      o.type = "sine";
      o.frequency.value = bed.drone[0] * 1.5;
      const g = ctx.createGain();
      g.gain.value = 0.07;
      o.connect(g);
      g.connect(flt);
      o.start();
      bgmNodes.push(o, g);
    }

    if (bed.pulse) {
      const o = ctx.createOscillator();
      o.type = "sine";
      o.frequency.value = bed.drone[0] * 2;
      const g = ctx.createGain();
      g.gain.value = 0.04;
      const lfo = ctx.createOscillator();
      lfo.frequency.value = 1.1;
      const lg = ctx.createGain();
      lg.gain.value = 0.035;
      lfo.connect(lg);
      lg.connect(g.gain);
      o.connect(g);
      g.connect(flt);
      o.start();
      lfo.start();
      bgmNodes.push(o, g, lfo, lg);
    }

    let step = 0;
    const tick = () => {
      if (bgmId !== id || !ctx) return;
      if (Math.random() > 0.78) { step += 1; return; }
      const f = bed.scale[step % bed.scale.length];
      step += 1;
      const t = ctx.currentTime;
      const o = ctx.createOscillator();
      o.type = bed.wave;
      o.frequency.value = f;
      const g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t);
      g.gain.exponentialRampToValueAtTime(bed.amp, t + 0.06);
      g.gain.exponentialRampToValueAtTime(0.0001, t + bed.step * 0.85);
      o.connect(g);
      g.connect(flt);
      o.start(t);
      o.stop(t + bed.step);
    };
    tick();
    bgmTimer = setInterval(tick, bed.step * 1000);
  }

  function startBgm(id) {
    if (!ac()) return;
    if (!unlocked) { wantedBgm = id; return; }
    if (ctx.state === "suspended") ctx.resume();
    if (id === bgmId) return;
    stopBgm(0.55);
    wantedBgm = id;
    bgmId = id;
    tryFetch(id);
    if (fileBuf[id]) playFile(id);
    else startProcedural(id);
  }

  function sfx(id) {
    if (!id) return;
    if (!ac()) return;
    if (!unlocked) { unlock(); }
    if (!ctx) return;
    if (ctx.state === "suspended") ctx.resume();
    tryFetch(id);
    const t = ctx.currentTime + 0.001;
    if (fileBuf[id]) { playFile(id); return; }
    const fn = synthSfx[id];
    if (fn) fn(t);
  }

  function bgm(id) {
    wantedBgm = id;
    if (!id) { stopBgm(0.5); return; }
    startBgm(id);
  }

  function duck(on) {
    ducked = !!on;
    if (!ctx || !duckGain) return;
    const now = ctx.currentTime;
    duckGain.gain.cancelScheduledValues(now);
    duckGain.gain.setValueAtTime(duckGain.gain.value, now);
    duckGain.gain.linearRampToValueAtTime(ducked ? 0.42 : 1, now + 0.25);
  }

  global.KFAudio = {
    unlock,
    sfx,
    bgm,
    duck,
    current() { return bgmId; },
  };
})(window);
