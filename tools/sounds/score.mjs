// The score of OpenDisplay's sounds: every sound is a list of notes, and renderSound
// turns the list into samples. It is the operating manual's `sounds.js`, and here each note
// also has a place between left and right.
// After a change, run `node tools/sounds/render.mjs`.
// Codes are permanent, like the state codes: add new ones at the end, never renumber.

// side = its place from -1 (left) to 1 (right). A phrase to the receiver moves to the right.
export const NOTES = {
  D: { hz: 587.33, name: "d", side: -0.8, means: "transmitter" },
  A: { hz: 880, name: "a", side: 0, means: "the link" },
  E: { hz: 1318.51, name: "e", side: 0.8, means: "receiver" },
  X: { hz: 415.3, name: "g sharp", side: 0, means: "fault" }, // outside the scale, for s6 and s9 only
};
export const STEP = 90; // ms between two notes on one device
export const HANDOVER = 300; // ms at least before the other device answers. less sounds like one device, not two.

/* Two voices. `h` lists the harmonics as [multiple, amount]. Higher ones fade sooner. */
export const VOICES = {
  tx: { h: [[1, 1], [3, 0.33], [5, 0.2], [7, 0.14], [9, 0.09]], fade: 0.7, tick: 0.1 },
  rx: { h: [[1, 1], [2, 0.3], [3, 0.1], [4, 0.05]], fade: 0.5, tick: 0.03 },
};

// A note: on = the mac that plays it, at = start in ms, len = ms until it has faded out.
const n = (on, note, at, len, gain = 1, voice = on) => ({ on, note, at, len, gain, voice });
// One line across two macs. The transmitter holds d while the receiver climbs on. Each note
// has one player: a note that comes back from the other mac sounds like an echo, not an answer.
const LIVE = [n("tx", "D", 0, 700, 0.9), n("rx", "A", HANDOVER, 160), n("rx", "E", HANDOVER + STEP, 560)];

/* level = peak in dBFS. states = the state codes that play it. */
export const SOUNDS = {
  near:       { code: "s1", word: "near", states: ["t1"], level: -20, when: "a new device appears on page 1.", notes: [n("tx", "E", 0, 150, 1, "rx")] },
  connect:    { code: "s2", word: "connect", states: ["t2"], level: -18, when: "you press connect or retry.", notes: [n("tx", "D", 0, 120)] },
  live:       { code: "s3", word: "live", states: ["t3", "t4", "r1"], level: -14, when: "the picture arrives on the other mac.", notes: LIVE },
  asleep:     { code: "s4", word: "asleep", states: ["t5"], level: -20, when: "the receiver goes to sleep.", notes: [n("tx", "E", 0, 200, 0.8, "rx"), n("tx", "A", 180, 480, 1, "rx")] },
  dropped:    { code: "s5", word: "dropped", states: ["t8"], level: -16, when: "wifi drops and the app tries again.", notes: [n("tx", "A", 0, 80), n("tx", "A", 180, 80, 0.7)] },
  failed:     { code: "s6", word: "failed", states: ["t6", "r5"], level: -14, when: "it did not start and needs you.", notes: [n("tx", "D", 0, 100, 0.8), n("tx", "X", 90, 360)] },
  cross:      { code: "s7", word: "cross", states: ["t7", "r3"], level: -26, when: "the pointer crosses to the other mac.", notes: [n("rx", "A", 0, 45, 0.7), n("rx", "E", 45, 90)] },
  disconnect: { code: "s8", word: "disconnect", states: ["t1"], level: -16, when: "you end a session.", notes: [n("rx", "E", 0, 160), n("rx", "A", STEP, 700, 0.85), n("tx", "D", STEP + HANDOVER, 520)] },
  lost:       { code: "s9", word: "lost", states: ["t0"], level: -14, when: "the connection is gone and the app stopped trying.", notes: [n("tx", "A", 0, 80), n("tx", "A", 90, 80, 0.8), n("tx", "X", 180, 420)] },
};
/* The pointer comes home: s7 turned round, on the transmitter. */
export const CROSS_BACK = { ...SOUNDS.cross, notes: [n("tx", "A", 0, 45, 0.7), n("tx", "D", 45, 90)] };

export const lengthOf = s => Math.max(...s.notes.map(x => x.at + x.len));

/* One note, added into `out` from sample `i0`. */
function addNote(out, x, rate) {
  const { hz } = NOTES[x.note], v = VOICES[x.voice], i0 = Math.round((x.at / 1000) * rate), count = Math.round((x.len / 1000) * rate);
  let noise = 0x5a5a;
  for (let i = 0; i < count && i0 + i < out.length; i++) {
    const t = i / rate, left = (count - i) / rate;
    const turns = hz * (t + 0.0012 * (1 - Math.exp(-t / 0.004))); // starts slightly sharp: the blip
    let y = 0;
    for (const [k, a] of v.h) if (k * hz < rate * 0.45) y += a * Math.sin(2 * Math.PI * k * turns) * Math.exp((-4.6 * t * Math.pow(k, v.fade)) / (x.len / 1000));
    noise = (noise >> 1) ^ (-(noise & 1) & 0xb400); // a fixed noise, so each render is the same
    y += v.tick * (noise / 32768 - 1) * Math.exp(-t / 0.0015);
    out[i0 + i] += x.gain * y * Math.min(1, t / 0.002) * Math.min(1, left / 0.008);
  }
}
/* Returns { tx, rx }: left and right for each mac, at the same level balance. The level is the
   peak of all notes in one channel, so the place of a note does not change how strong it is. */
export function renderSound(sound, rate = 48000) {
  const size = Math.ceil((lengthOf(sound) / 1000) * rate) + 1, block = () => new Float32Array(size);
  const part = { tx: [block(), block()], rx: [block(), block()] }, all = block();
  for (const x of sound.notes) {
    const alone = block(), turn = ((NOTES[x.note].side + 1) * Math.PI) / 4, [left, right] = part[x.on];
    addNote(alone, x, rate);
    for (let i = 0; i < size; i++) { all[i] += alone[i]; left[i] += alone[i] * Math.cos(turn); right[i] += alone[i] * Math.sin(turn); }
  }
  const top = all.reduce((most, y) => Math.max(most, Math.abs(y)), 0);
  const g = Math.pow(10, sound.level / 20) / (top || 1);
  for (const channel of [...part.tx, ...part.rx]) for (let i = 0; i < size; i++) channel[i] *= g;
  return part;
}
