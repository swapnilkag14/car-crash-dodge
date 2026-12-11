// Generates the placeholder sound effects in assets/audio/.
// Run from the project root:  dart run tool/gen_sfx.dart
//
// Everything is synthesised here (no third-party samples), so the output is
// free to use. Replace with final audio later; see assets/audio/CREDITS.md.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 44100;
final rng = Random(7); // fixed seed → reproducible files

void main() {
  Directory('assets/audio').createSync(recursive: true);
  write('engine_loop', engineLoop());
  write('screech_loop', screechLoop());
  write('hit', hit());
  write('crash', crash());
  write('explosion', explosion());
  write('coin', coin());
  write('siren', siren());
  write('powerup', powerup());
  write('nitro', nitro());
  write('shield', shield());
  write('music_base', musicBase());
  write('music_drums', musicDrums());
  write('music_lead', musicLead());
  stdout.writeln('Wrote 13 files to assets/audio/');
}

// ------------------------------------------------------------------ sounds

/// Two-tone warning siren, ~1.2 s (matches the police warning time).
Float64List siren() {
  final n = (sampleRate * 1.2).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final hi = (t * 4).floor().isEven; // swaps every 0.25 s
    phase += (hi ? 960.0 : 720.0) / sampleRate;
    final env = min(1.0, t / 0.03) * min(1.0, (1.2 - t) / 0.08);
    out[i] = (0.6 * square(phase) + 0.4 * sin(2 * pi * phase)) * env;
  }
  return normalize(lowPass(out, 0.3), 0.55);
}

/// Rising arpeggio for shield / repair / nitro / magnet pickups.
Float64List powerup() {
  final n = (sampleRate * 0.35).round();
  final out = Float64List(n);
  const notes = [523.0, 659.0, 784.0, 1047.0];
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final step = min(notes.length - 1, (t / 0.07).floor());
    phase += notes[step] / sampleRate;
    out[i] = (0.5 * square(phase) + 0.5 * sin(2 * pi * phase)) * exp(-t * 4);
  }
  return normalize(lowPass(out, 0.35), 0.6);
}

/// Whoosh: noise sweeping up in brightness, plus a rising tone.
Float64List nitro() {
  final n = (sampleRate * 0.9).round();
  final out = Float64List(n);
  var low = 0.0;
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final a = 0.02 + 0.3 * (t / 0.9);
    low += a * (noise() - low);
    phase += (180 + 520 * t) / sampleRate;
    final env = min(1.0, t / 0.05) * exp(-max(0.0, t - 0.4) * 5);
    out[i] = (low * 1.2 + 0.25 * saw(phase)) * env;
  }
  return normalize(out, 0.7);
}

/// Bright "tink" when the shield absorbs a hit.
Float64List shield() {
  final n = (sampleRate * 0.45).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    out[i] =
        (sin(2 * pi * 1480 * t) + 0.6 * sin(2 * pi * 2220 * t)) * exp(-t * 9);
  }
  return normalize(out, 0.6);
}

/// 1 s loop. Every frequency is a whole number of cycles per second, so the
/// loop is seamless. Pitch is changed at runtime with playback speed.
Float64List engineLoop() {
  const n = sampleRate;
  // Two periods are generated and only the second kept, so the low-pass
  // filter has settled and the loop point does not click.
  final out = Float64List(n * 2);
  const base = 60.0;
  for (var i = 0; i < n * 2; i++) {
    final t = i / sampleRate;
    // Firing pulses: amplitude modulation at half the base frequency.
    final pulse = 0.65 + 0.35 * sin(2 * pi * 30 * t);
    var s = 0.0;
    s += 0.55 * saw(base * t);
    s += 0.30 * sin(2 * pi * base * 2 * t);
    s += 0.18 * square(base * 3 * t);
    s += 0.08 * sin(2 * pi * base * 5 * t);
    out[i] = s * pulse;
  }
  final filtered = lowPass(out, 0.25);
  return normalize(Float64List.fromList(filtered.sublist(n)), 0.6);
}

/// 1 s loop of a wobbly squeal plus hiss; crossfaded so the loop is seamless.
Float64List screechLoop() {
  const n = sampleRate;
  const fade = sampleRate ~/ 10;
  final raw = Float64List(n + fade);
  var phase = 0.0;
  for (var i = 0; i < raw.length; i++) {
    final t = i / sampleRate;
    final freq = 1650 + 120 * sin(2 * pi * 7 * t) + 40 * sin(2 * pi * 23 * t);
    phase += freq / sampleRate;
    final tone = 0.6 * sin(2 * pi * phase) + 0.2 * sin(4 * pi * phase);
    final hiss = 0.35 * noise();
    raw[i] = tone + hiss;
  }
  return normalize(crossfadeLoop(highPass(raw, 0.05), n, fade), 0.5);
}

/// Low thump + crunch for the player taking damage.
Float64List hit() {
  final n = (sampleRate * 0.4).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final freq = 140 * exp(-t * 9) + 45;
    phase += freq / sampleRate;
    final thump = sin(2 * pi * phase) * exp(-t * 10);
    final crunch = noise() * exp(-t * 28) * 0.7;
    out[i] = thump + crunch;
  }
  return normalize(lowPass(out, 0.35), 0.9);
}

/// Metallic clank: inharmonic partials + noise burst.
Float64List crash() {
  final n = (sampleRate * 0.6).round();
  final out = Float64List(n);
  const partials = [310.0, 587.0, 893.0, 1342.0, 2011.0];
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    var s = 0.0;
    for (var k = 0; k < partials.length; k++) {
      s += sin(2 * pi * partials[k] * t) * exp(-t * (7 + k * 3)) / (k + 1);
    }
    s += noise() * exp(-t * 35) * 0.9;
    out[i] = s;
  }
  return normalize(out, 0.85);
}

/// Rumbling boom: low-passed noise with a pitch-dropping body.
Float64List explosion() {
  final n = (sampleRate * 1.3).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final env = t < 0.01 ? t / 0.01 : exp(-(t - 0.01) * 3.2);
    phase += (70 * exp(-t * 3) + 30) / sampleRate;
    out[i] = (noise() * 0.9 + sin(2 * pi * phase) * 0.6) * env;
  }
  return normalize(lowPass(lowPass(out, 0.08), 0.12), 0.95);
}

/// Two-note pickup blip.
Float64List coin() {
  final n = (sampleRate * 0.22).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    final freq = t < 0.07 ? 988.0 : 1319.0;
    out[i] = square(freq * t) * 0.5 * exp(-t * 9);
  }
  return normalize(lowPass(out, 0.4), 0.6);
}

// ------------------------------------------------------------------ helpers

double noise() => rng.nextDouble() * 2 - 1;
double saw(double cycles) => 2 * (cycles - cycles.floorToDouble()) - 1;
double square(double cycles) =>
    (cycles - cycles.floorToDouble()) < 0.5 ? 1 : -1;

/// One-pole low-pass; [a] in 0..1, smaller = darker.
Float64List lowPass(Float64List x, double a) {
  final y = Float64List(x.length);
  var prev = 0.0;
  for (var i = 0; i < x.length; i++) {
    prev += a * (x[i] - prev);
    y[i] = prev;
  }
  return y;
}

Float64List highPass(Float64List x, double a) {
  final low = lowPass(x, a);
  final y = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    y[i] = x[i] - low[i];
  }
  return y;
}

/// Blends the tail past [length] into the start so the loop has no click.
Float64List crossfadeLoop(Float64List x, int length, int fade) {
  final y = Float64List.fromList(x.sublist(0, length));
  for (var i = 0; i < fade; i++) {
    final w = i / fade;
    y[i] = x[i] * w + x[length + i] * (1 - w);
  }
  return y;
}

Float64List normalize(Float64List x, double peak) {
  var m = 0.0;
  for (final v in x) {
    m = max(m, v.abs());
  }
  if (m == 0) return x;
  final k = peak / m;
  for (var i = 0; i < x.length; i++) {
    x[i] *= k;
  }
  return x;
}

/// 16-bit mono PCM WAV.
void write(String name, Float64List samples) {
  final dataLen = samples.length * 2;
  final b = ByteData(44 + dataLen);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    b.setInt16(44 + i * 2, v, Endian.little);
  }
  File('assets/audio/$name.wav').writeAsBytesSync(b.buffer.asUint8List());
}

// ------------------------------------------------------------------ music
//
// Three layers of the same length that loop together; the game mixes them by
// intensity (base always, drums when it gets busy, lead at high intensity).
// 120 BPM, 4 bars of 4/4 = 8 s. Chords: Am – F – C – G.

const _bpm = 120.0;
const _bars = 4;
const _beat = 60 / _bpm; // seconds
final _loopLen = (sampleRate * _beat * 4 * _bars).round();

/// Chord tones (Hz) per bar, low octave.
const _chords = [
  [110.00, 130.81, 164.81], // Am
  [87.31, 110.00, 130.81], // F
  [130.81, 164.81, 196.00], // C
  [98.00, 123.47, 146.83], // G
];

/// Adds [voice] starting at [start], wrapping past the end so the loop
/// stays seamless.
void _mix(Float64List out, double startSec, Float64List voice, double gain) {
  final s = (startSec * sampleRate).round();
  for (var i = 0; i < voice.length; i++) {
    final j = (s + i) % out.length;
    out[j] += voice[i] * gain;
  }
}

Float64List _tone(
  double hz,
  double seconds, {
  double attack = 0.005,
  double decay = 6,
  double Function(double cycles)? wave,
}) {
  final n = (sampleRate * seconds).round();
  final out = Float64List(n);
  var phase = 0.0;
  final w = wave ?? (double c) => sin(2 * pi * c);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    phase += hz / sampleRate;
    final release = min(1.0, (seconds - t) / 0.02);
    out[i] = w(phase) * min(1.0, t / attack) * exp(-t * decay) * release;
  }
  return out;
}

/// Bass on eighth notes (root, root, octave pattern) plus a soft pad.
Float64List musicBase() {
  final out = Float64List(_loopLen);
  for (var bar = 0; bar < _bars; bar++) {
    final chord = _chords[bar];
    final barStart = bar * 4 * _beat;
    for (var e = 0; e < 8; e++) {
      final hz = chord[0] * (e % 4 == 3 ? 2 : 1);
      _mix(
        out,
        barStart + e * _beat / 2,
        lowPass(_tone(hz, _beat / 2, decay: 5, wave: saw), 0.08),
        0.8,
      );
    }
    // Pad: whole-bar chord, slow attack, an octave up.
    for (final f in chord) {
      _mix(
        out,
        barStart,
        _tone(f * 2, _beat * 4, attack: 0.3, decay: 0.4),
        0.18,
      );
    }
  }
  return normalize(out, 0.5);
}

/// Four-on-the-floor kick, snare on 2 and 4, off-beat hats.
Float64List musicDrums() {
  final out = Float64List(_loopLen);
  final kick = _kick();
  final snare = _snare();
  final hat = _hat();
  final beats = _bars * 4;
  for (var b = 0; b < beats; b++) {
    final t = b * _beat;
    _mix(out, t, kick, 1.0);
    if (b % 2 == 1) _mix(out, t, snare, 0.55);
    _mix(out, t + _beat / 2, hat, 0.3);
  }
  return normalize(out, 0.6);
}

Float64List _kick() {
  final n = (sampleRate * 0.25).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    phase += (45 + 110 * exp(-t * 30)) / sampleRate;
    out[i] = sin(2 * pi * phase) * exp(-t * 14);
  }
  return out;
}

Float64List _snare() {
  final n = (sampleRate * 0.2).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    out[i] = (noise() * 0.8 + 0.3 * sin(2 * pi * 190 * t)) * exp(-t * 22);
  }
  return highPass(out, 0.3);
}

Float64List _hat() {
  final n = (sampleRate * 0.05).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    out[i] = noise() * exp(-i / sampleRate * 70);
  }
  return highPass(out, 0.7);
}

/// Sixteenth-note arpeggio over the chord, two octaves up, with an echo.
Float64List musicLead() {
  final out = Float64List(_loopLen);
  const pattern = [0, 1, 2, 1, 0, 2, 1, 2];
  for (var bar = 0; bar < _bars; bar++) {
    final chord = _chords[bar];
    for (var s = 0; s < 16; s++) {
      final t = bar * 4 * _beat + s * _beat / 4;
      final hz = chord[pattern[s % pattern.length]] * 4;
      final note = lowPass(_tone(hz, _beat / 4, decay: 9, wave: square), 0.25);
      _mix(out, t, note, 0.5);
      _mix(out, t + _beat * 0.75, note, 0.18); // dotted-eighth echo
    }
  }
  return normalize(out, 0.4);
}
