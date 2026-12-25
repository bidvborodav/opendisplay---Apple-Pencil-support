// Writes One/Sounds/: one file for each half of each sound. With --check it writes
// nothing and fails if a file is missing, left over or not what the score says.
//
//   node tools/sounds/render.mjs [--check]
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { CROSS_BACK, SOUNDS, renderSound } from "./score.mjs";

const RATE = 48000;
const HEADER = 44; // bytes before the samples in a plain WAV file
const folder = new URL("../../One/Sounds/", import.meta.url);

const CHANNELS = 2;
const FRAME = CHANNELS * 2; // bytes: 16 bit for each channel

function wav(channels) {
  const size = channels[0].length * FRAME, b = Buffer.alloc(HEADER + size);
  b.write("RIFF", 0); b.writeUInt32LE(HEADER - 8 + size, 4); b.write("WAVEfmt ", 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(CHANNELS, 22);
  b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * FRAME, 28); b.writeUInt16LE(FRAME, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(size, 40);
  channels.forEach((c, k) => c.forEach((y, i) => b.writeInt16LE(Math.round(y * 32767), HEADER + i * FRAME + k * 2)));
  return b;
}

const files = new Map();
for (const [id, sound] of Object.entries({ ...SOUNDS, "cross-back": CROSS_BACK })) {
  const part = renderSound(sound, RATE);
  for (const half of ["tx", "rx"]) {
    const notes = sound.notes.filter((n) => n.on === half);
    if (!notes.length) continue;
    // The wait before a half stays in the file. The silence after it does not.
    const end = Math.max(...notes.map((n) => n.at + n.len));
    files.set(`${id}-${half}.wav`, wav(part[half].map((c) => c.subarray(0, Math.round((end / 1000) * RATE)))));
  }
}

if (process.argv.includes("--check")) {
  // One step of 16 bit is allowed: another Node version may round a sine differently.
  const same = (a, b) => a.length === b.length && a.subarray(0, HEADER).equals(b.subarray(0, HEADER))
    && Array.from({ length: (a.length - HEADER) / 2 }, (_, i) => HEADER + i * 2)
      .every((i) => Math.abs(a.readInt16LE(i) - b.readInt16LE(i)) <= 1);
  const wrong = [...files].filter(([name, data]) => !existsSync(new URL(name, folder)) || !same(readFileSync(new URL(name, folder)), data)).map(([name]) => name);
  const left = readdirSync(folder).filter((name) => !files.has(name));
  if (wrong.length || left.length) {
    console.error(`not what the score says: ${[...wrong, ...left].join(", ")}`);
    process.exit(1);
  }
} else {
  mkdirSync(folder, { recursive: true });
  for (const [name, data] of files) writeFileSync(new URL(name, folder), data);
}
console.log(`${files.size} files, ${Math.round([...files.values()].reduce((sum, f) => sum + f.length, 0) / 1024)} KB`);
