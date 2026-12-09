const { spawnSync } = require('child_process');
const path = require('path');
const fs = require('fs');
const { getFfmpegBinary } = require('./ffmpegBuilder');

/**
 * Uses FFmpeg stderr probing to extract media duration (in seconds) and whether it has audio/video.
 */
function probeMedia(filePath) {
  const bin = getFfmpegBinary();
  const res = spawnSync(bin, ['-i', filePath], { encoding: 'utf8', windowsHide: true });
  const stderr = res.stderr || '';

  let duration = 5.0;
  const durMatch = stderr.match(/Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)/);
  if (durMatch) {
    duration =
      parseInt(durMatch[1], 10) * 3600 +
      parseInt(durMatch[2], 10) * 60 +
      parseFloat(durMatch[3]);
  }

  const hasVideo = /Stream #\d+:\d+.*Video:/i.test(stderr);
  const hasAudio = /Stream #\d+:\d+.*Audio:/i.test(stderr);

  return {
    duration: Number.isFinite(duration) && duration > 0 ? Number(duration.toFixed(2)) : 5.0,
    hasVideo,
    hasAudio,
  };
}

/**
 * Generates a JPEG thumbnail for video/image files.
 */
function generateThumbnail(filePath, outThumbPath) {
  const bin = getFfmpegBinary();
  fs.mkdirSync(path.dirname(outThumbPath), { recursive: true });
  const res = spawnSync(
    bin,
    ['-y', '-i', filePath, '-ss', '00:00:00.2', '-vframes', '1', '-vf', 'scale=320:-2', outThumbPath],
    { encoding: 'utf8', windowsHide: true }
  );
  return res.status === 0 && fs.existsSync(outThumbPath);
}

/**
 * Extracts normalized waveform peaks (0.05..1.0) from an audio/video file via PCM sampling.
 */
function extractWaveform(filePath, bars = 48) {
  const bin = getFfmpegBinary();
  const res = spawnSync(
    bin,
    ['-i', filePath, '-ac', '1', '-ar', '4000', '-f', 's16le', '-t', '120', 'pipe:1'],
    { maxBuffer: 15 * 1024 * 1024, windowsHide: true }
  );

  if (res.status !== 0 || !res.stdout || res.stdout.length < 4) {
    return generateFallbackWaveform(bars);
  }

  const buf = res.stdout;
  const sampleCount = Math.floor(buf.length / 2);
  if (sampleCount < bars) return generateFallbackWaveform(bars);

  const step = Math.floor(sampleCount / bars);
  const peaks = [];
  let maxPeak = 1;

  for (let i = 0; i < bars; i++) {
    let localMax = 0;
    const start = i * step;
    const end = Math.min(sampleCount, start + step);
    for (let s = start; s < end; s += Math.max(1, Math.floor(step / 64))) {
      const sample = Math.abs(buf.readInt16LE(s * 2));
      if (sample > localMax) localMax = sample;
    }
    if (localMax > maxPeak) maxPeak = localMax;
    peaks.push(localMax);
  }

  return peaks.map((p) => Number(Math.max(0.08, Math.min(1.0, p / maxPeak)).toFixed(3)));
}

function generateFallbackWaveform(bars = 48) {
  const out = [];
  for (let i = 0; i < bars; i++) {
    const v = 0.25 + 0.65 * Math.abs(Math.sin(i * 0.45) * Math.cos(i * 0.17));
    out.push(Number(v.toFixed(3)));
  }
  return out;
}

/**
 * Detects silent intervals in a media file using FFmpeg silencedetect and returns speech/active segments.
 */
function detectNonSilentSegments(filePath, { noiseDb = -30, minSilenceDur = 0.4 } = {}) {
  const bin = getFfmpegBinary();
  const { duration } = probeMedia(filePath);
  const res = spawnSync(
    bin,
    [
      '-i',
      filePath,
      '-af',
      `silencedetect=noise=${noiseDb}dB:d=${minSilenceDur}`,
      '-f',
      'null',
      '-',
    ],
    { encoding: 'utf8', windowsHide: true }
  );

  const stderr = res.stderr || '';
  const silences = [];
  let currentStart = null;

  for (const line of stderr.split(/\r?\n/)) {
    const sMatch = line.match(/silence_start:\s*(\d+(?:\.\d+)?)/);
    if (sMatch) {
      currentStart = parseFloat(sMatch[1]);
    }
    const eMatch = line.match(/silence_end:\s*(\d+(?:\.\d+)?)/);
    if (eMatch && currentStart !== null) {
      silences.push({ start: currentStart, end: parseFloat(eMatch[1]) });
      currentStart = null;
    }
  }
  if (currentStart !== null) {
    silences.push({ start: currentStart, end: duration });
  }

  // Invert silences -> active segments
  const segments = [];
  let cursor = 0;
  for (const s of silences) {
    if (s.start - cursor > 0.25) {
      segments.push({
        trimStart: Number(cursor.toFixed(2)),
        duration: Number((s.start - cursor).toFixed(2)),
      });
    }
    cursor = Math.max(cursor, s.end);
  }
  if (duration - cursor > 0.25) {
    segments.push({
      trimStart: Number(cursor.toFixed(2)),
      duration: Number((duration - cursor).toFixed(2)),
    });
  }

  return { duration, silences, segments };
}

module.exports = {
  probeMedia,
  generateThumbnail,
  extractWaveform,
  generateFallbackWaveform,
  detectNonSilentSegments,
};
