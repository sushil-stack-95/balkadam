import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.resolve(__dirname, '../../app/assets/audio');
fs.mkdirSync(outDir, { recursive: true });

const SAMPLE_RATE = 22050;

function writeWav(filename, samples) {
  const numSamples = samples.length;
  const dataSize = numSamples * 2;
  const buf = Buffer.alloc(44 + dataSize);
  buf.write('RIFF', 0);
  buf.writeUInt32LE(36 + dataSize, 4);
  buf.write('WAVE', 8);
  buf.write('fmt ', 12);
  buf.writeUInt32LE(16, 16); // PCM
  buf.writeUInt16LE(1, 20);  // linear PCM
  buf.writeUInt16LE(1, 22);  // mono
  buf.writeUInt32LE(SAMPLE_RATE, 24);
  buf.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36);
  buf.writeUInt32LE(dataSize, 40);

  for (let i = 0; i < numSamples; i++) {
    const clamped = Math.max(-1, Math.min(1, samples[i]));
    buf.writeInt16LE(Math.round(clamped * 32767), 44 + i * 2);
  }
  fs.writeFileSync(path.join(outDir, filename), buf);
}

function makeWarmNote(freq, durationSec = 0.55, volume = 0.45) {
  const len = Math.floor(SAMPLE_RATE * durationSec);
  const out = new Float32Array(len);
  for (let i = 0; i < len; i++) {
    const t = i / SAMPLE_RATE;
    const attack = Math.min(1, t / 0.012);
    const decay = Math.exp(-t * 5.2);
    // Warm marimba-like blend (fundamental + gentle 2nd harmonic)
    const wave = Math.sin(2 * Math.PI * freq * t) + 0.18 * Math.sin(2 * Math.PI * freq * 2 * t);
    out[i] = wave * attack * decay * volume;
  }
  return out;
}

function makeBubblePop() {
  const len = Math.floor(SAMPLE_RATE * 0.14);
  const out = new Float32Array(len);
  let phase = 0;
  for (let i = 0; i < len; i++) {
    const t = i / SAMPLE_RATE;
    const freq = 320 + 780 * (t / 0.14);
    phase += (2 * Math.PI * freq) / SAMPLE_RATE;
    const env = Math.sin(Math.PI * (t / 0.14));
    out[i] = Math.sin(phase) * env * 0.45;
  }
  return out;
}

function makeSequence(notes) {
  const chunks = notes.map(([f, d]) => makeWarmNote(f, d, 0.35));
  const total = chunks.reduce((s, c) => s + c.length, 0);
  const out = new Float32Array(total);
  let offset = 0;
  for (const c of chunks) {
    out.set(c, offset);
    offset += Math.floor(c.length * 0.72);
    if (offset + c.length > total) break;
  }
  return out;
}

// Indian Sargam C-major xylophone notes (Sa Re Ga Ma Pa Dha Ni)
const sargam = [
  ['sa.wav', 261.63],
  ['re.wav', 293.66],
  ['ga.wav', 329.63],
  ['ma.wav', 349.23],
  ['pa.wav', 392.00],
  ['dha.wav', 440.00],
  ['ni.wav', 493.88],
];

for (const [name, freq] of sargam) {
  writeWav(name, makeWarmNote(freq, 0.65, 0.45));
}
writeWav('bubble_pop.wav', makeBubblePop());
writeWav('chime_star.wav', makeSequence([[523.25, 0.35], [659.25, 0.35], [783.99, 0.5]]));
writeWav('shabash.wav', makeSequence([[392.0, 0.25], [493.88, 0.25], [587.33, 0.25], [783.99, 0.55]]));

console.log(`Generated ${sargam.length + 3} warm audio SFX files in app/assets/audio/`);
