// SPDX-License-Identifier: MIT
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const sampleRate = 32_000;
const cycle = 2 * Math.PI;
const smooth = x => {
    const u = Math.max(0, Math.min(1, x));
    return u * u * (3 - 2 * u);
};

function tone(track, at, seconds, from, to, gain, { fm = 0.3, ratio = 2, decay = 3, attack = 0.005, harmonics = 0.12 } = {}) {
    const start = Math.round(at * sampleRate);
    const samples = Math.min(Math.round(seconds * sampleRate), track.length - start);
    const logarithm = Math.log(to / from);
    for (let i = 0; i < samples; i++) {
        const time = i / sampleRate;
        const progress = time / seconds;
        const phase = cycle * from * (logarithm === 0 ? time : seconds * Math.expm1(logarithm * progress) / logarithm);
        const envelope = smooth(time / attack) * Math.exp(-decay * progress) * smooth((1 - progress) / 0.23);
        const modulation = fm * Math.exp(-4 * progress) * Math.sin(phase * ratio);
        const core = Math.sin(phase + modulation) + harmonics * Math.sin(2 * phase + 0.19);
        track[start + i] += gain * envelope * core;
    }
}

function noise(track, at, seconds, low, high, gain, seed) {
    const start = Math.round(at * sampleRate);
    const samples = Math.min(Math.round(seconds * sampleRate), track.length - start);
    const highPole = 1 - Math.exp(-cycle * high / sampleRate);
    const lowPole = 1 - Math.exp(-cycle * low / sampleRate);
    let upper = 0, lower = 0;
    for (let i = 0; i < samples; i++) {
        seed ^= seed << 13;
        seed ^= seed >>> 17;
        seed ^= seed << 5;
        const white = (seed >>> 0) / 0x80000000 - 1;
        upper += highPole * (white - upper);
        lower += lowPole * (upper - lower);
        const progress = i / samples;
        const envelope = smooth(i / (0.004 * sampleRate)) * (1 - progress) ** 3;
        track[start + i] += gain * (upper - lower) * envelope;
    }
}

function echo(track, milliseconds, gain) {
    const delay = Math.round(milliseconds * sampleRate / 1000);
    for (let i = delay; i < track.length; i++) track[i] += track[i - delay] * gain;
}

function voice(seconds, peak, layers) {
    const track = new Float64Array(Math.round(seconds * sampleRate));
    layers(track);
    let loudest = 0;
    const release = sampleRate * 0.014;
    for (let i = 0; i < track.length; i++) {
        track[i] = Math.tanh(track[i] * 1.08) * smooth((track.length - 1 - i) / release);
        loudest = Math.max(loudest, Math.abs(track[i]));
    }
    return Int16Array.from(track, value => Math.round(value * peak * 32767 / loudest));
}

const cleanBell = { fm: 0.44, ratio: 2.01, attack: 0.004, decay: 2.6 };
const effects = {
    start: voice(0.29, 0.63, s => {
        tone(s, 0, 0.15, 415.3, 440, 0.64, cleanBell);
        tone(s, 0.052, 0.14, 587.33, 587.33, 0.55, cleanBell);
        tone(s, 0.100, 0.16, 880, 880, 0.52, cleanBell);
        tone(s, 0.112, 0.13, 1174.66, 1174.66, 0.13, cleanBell);
        echo(s, 37, 0.15);
    }),
    pack: voice(0.15, 0.53, s => {
        tone(s, 0, 0.066, 540, 780, 0.56, { fm: 0.65, attack: 0.003 });
        tone(s, 0.034, 0.081, 880, 1109, 0.48, cleanBell);
        noise(s, 0.001, 0.032, 1000, 3600, 0.15, 31);
        echo(s, 24, 0.16);
    }),
    shield: voice(0.21, 0.55, s => {
        tone(s, 0, 0.18, 659.25, 659.25, 0.52, cleanBell);
        tone(s, 0.026, 0.15, 987.77, 987.77, 0.32, { fm: 0.82, ratio: 1.49, decay: 2.1 });
        tone(s, 0.036, 0.11, 1975.54, 1975.54, 0.075, cleanBell);
        echo(s, 31, 0.19);
    }),
    slow: voice(0.26, 0.55, s => {
        tone(s, 0, 0.23, 960, 395, 0.68, { fm: 0.72, ratio: 1.5, attack: 0.013, decay: 2.1 });
        tone(s, 0.045, 0.16, 660, 294, 0.25, { fm: 0.48, attack: 0.016 });
        echo(s, 41, 0.25);
    }),
    gravwarn: voice(0.235, 0.59, s => {
        tone(s, 0.000, 0.091, 365, 520, 0.55, { fm: 0.91, ratio: 2.6, decay: 1.9, harmonics: 0.2 });
        tone(s, 0.067, 0.132, 490, 785, 0.64, { fm: 0.87, ratio: 2.55, decay: 2.2, harmonics: 0.24 });
        tone(s, 0.077, 0.124, 710, 998, 0.21, { fm: 0.41, ratio: 1.45, decay: 3.1 });
        noise(s, 0.066, 0.101, 480, 2350, 0.32, 446);
        echo(s, 31, 0.20);
    }),
    gravity: voice(0.58, 0.66, s => {
        noise(s, 0, 0.175, 340, 2780, 0.45, 183);
        tone(s, 0, 0.45, 1060, 298, 0.41, { fm: 1.37, ratio: 1.5, attack: 0.012, decay: 2.4 });
        tone(s, 0.018, 0.532, 498, 151, 0.65, { fm: 0.98, ratio: 1.5, attack: 0.018, decay: 1.4, harmonics: 0.32 });
        tone(s, 0.037, 0.49, 507, 158, 0.24, { fm: 0.62, ratio: 2.2, attack: 0.02, decay: 1.7 });
        tone(s, 0.098, 0.43, 206, 96, 0.25, { fm: 0.23, attack: 0.022, decay: 1.9, harmonics: 0.29 });
        for (let i = 0; i < s.length; i++) {
            const time = i / sampleRate;
            const pulse = 0.5 + 0.5 * Math.sin(cycle * time * (5 + 6 * time));
            s[i] *= 0.66 + 0.34 * pulse;
        }
        echo(s, 46, 0.21);
    }),
    level: voice(0.235, 0.64, s => {
        tone(s, 0, 0.11, 659.25, 659.25, 0.52, cleanBell);
        tone(s, 0.040, 0.11, 880, 880, 0.51, cleanBell);
        tone(s, 0.083, 0.13, 1174.66, 1174.66, 0.48, cleanBell);
        echo(s, 29, 0.17);
    }),
    break: voice(0.18, 0.70, s => {
        noise(s, 0, 0.112, 550, 3900, 0.71, 109);
        tone(s, 0, 0.125, 1040, 370, 0.52, { fm: 0.64, ratio: 1.78, attack: 0.003 });
        tone(s, 0.028, 0.10, 450, 310, 0.30, { harmonics: 0.25 });
        echo(s, 26, 0.16);
    }),
    hit: voice(0.17, 0.72, s => {
        tone(s, 0, 0.15, 365, 132, 0.74, { fm: 0.84, ratio: 2.6, attack: 0.003, harmonics: 0.36 });
        tone(s, 0.009, 0.075, 520, 210, 0.37, { fm: 0.42, attack: 0.002 });
        noise(s, 0.008, 0.064, 380, 2650, 0.48, 413);
    }),
    life: voice(0.335, 0.69, s => {
        tone(s, 0, 0.16, 440, 440, 0.60, cleanBell);
        tone(s, 0.044, 0.16, 587.33, 587.33, 0.49, cleanBell);
        tone(s, 0.09, 0.19, 739.99, 739.99, 0.45, cleanBell);
        tone(s, 0.112, 0.185, 880, 880, 0.42, cleanBell);
        tone(s, 0.123, 0.16, 1174.66, 1174.66, 0.21, cleanBell);
        echo(s, 36, 0.19);
    }),
    bomb: voice(0.365, 0.65, s => {
        tone(s, 0, 0.238, 290, 104, 0.81, { fm: 0.70, ratio: 1.53, decay: 2.2, harmonics: 0.50 });
        tone(s, 0.014, 0.185, 530, 171, 0.58, { fm: 0.45, attack: 0.003, harmonics: 0.24 });
        noise(s, 0, 0.23, 430, 4700, 0.90, 719);
        noise(s, 0.061, 0.22, 290, 1730, 0.45, 532);
        tone(s, 0.094, 0.22, 802, 385, 0.23, { fm: 0.75, attack: 0.016, decay: 2.2 });
        echo(s, 49, 0.24);
    }),
    over: voice(0.39, 0.62, s => {
        tone(s, 0, 0.14, 587.33, 577, 0.48, cleanBell);
        tone(s, 0.072, 0.16, 440, 433, 0.48, cleanBell);
        tone(s, 0.141, 0.19, 349.23, 334, 0.48, { fm: 0.37, decay: 2.1 });
        tone(s, 0.178, 0.18, 293.66, 291, 0.38, cleanBell);
        echo(s, 47, 0.23);
    }),
};

function wave(pcm) {
    const buffer = Buffer.alloc(44 + pcm.length * 2);
    buffer.write('RIFF', 0);
    buffer.writeUInt32LE(buffer.length - 8, 4);
    buffer.write('WAVEfmt ', 8);
    buffer.writeUInt32LE(16, 16);
    buffer.writeUInt16LE(1, 20);
    buffer.writeUInt16LE(1, 22);
    buffer.writeUInt32LE(sampleRate, 24);
    buffer.writeUInt32LE(sampleRate * 2, 28);
    buffer.writeUInt16LE(2, 32);
    buffer.writeUInt16LE(16, 34);
    buffer.write('data', 36);
    buffer.writeUInt32LE(pcm.length * 2, 40);
    for (let i = 0; i < pcm.length; i++) buffer.writeInt16LE(pcm[i], 44 + i * 2);
    return buffer;
}

const check = process.argv.includes('--check');
const output = new URL('../SCRIPTS/UltraDot/sfx/', import.meta.url);
const demo = new URL('../dist/Ultra-Dot-SFX-Demo.wav', import.meta.url);
if (!check) {
    mkdirSync(output, { recursive: true });
    mkdirSync(new URL('.', demo), { recursive: true });
}

function save(path, pcm) {
    const expected = wave(pcm);
    if (!check) writeFileSync(path, expected);
    else if (!readFileSync(path).equals(expected)) throw new Error(`Generated audio differs: ${path.pathname}`);
}

const gap = Math.round(0.215 * sampleRate);
let offset = gap;
const montage = new Int16Array(offset + Object.values(effects).reduce((sum, pcm) => sum + pcm.length + gap, 0));
for (const [name, pcm] of Object.entries(effects)) {
    save(new URL(`${name}.wav`, output), pcm);
    montage.set(pcm, offset);
    offset += pcm.length + gap;
}
const includeDemo = !check || existsSync(demo);
if (includeDemo) save(demo, montage);
const preview = includeDemo ? ` and ${(montage.length / sampleRate).toFixed(2)} s preview` : '';
console.log(`${check ? 'Verified' : 'Rendered'} ${Object.keys(effects).length} effects at ${sampleRate} Hz mono PCM${preview}.`);
