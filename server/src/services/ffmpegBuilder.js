const path = require('path');

let ffmpegStaticPath = null;
try {
  ffmpegStaticPath = require('ffmpeg-static');
} catch (_) {
  ffmpegStaticPath = null;
}

function getFfmpegBinary() {
  return process.env.FFMPEG_PATH || ffmpegStaticPath || 'ffmpeg';
}

function ensureEven(n) {
  const rounded = Math.round(n);
  return rounded % 2 === 0 ? rounded : rounded + 1;
}

function resolveDimensions(aspectRatio = '16:9', resolution = '1080p') {
  const baseHeights = {
    '720p': 720,
    '1080p': 1080,
    '4k': 2160,
  };
  const h = baseHeights[resolution] || 1080;

  switch (aspectRatio) {
    case '9:16': {
      // Portrait: height is the long edge (e.g., 1080x1920 for 1080p)
      const width = h;
      const height = ensureEven((h * 16) / 9);
      return { width: ensureEven(width), height };
    }
    case '1:1': {
      const size = ensureEven(h);
      return { width: size, height: size };
    }
    case '16:9':
    default: {
      const width = ensureEven((h * 16) / 9);
      return { width, height: ensureEven(h) };
    }
  }
}

function buildAtempoChain(speed) {
  const clamped = Math.max(0.25, Math.min(4.0, Number(speed) || 1.0));
  if (Math.abs(clamped - 1.0) < 0.01) return [];
  const filters = [];
  let remaining = clamped;
  while (remaining > 2.0) {
    filters.push('atempo=2.0');
    remaining /= 2.0;
  }
  while (remaining < 0.5) {
    filters.push('atempo=0.5');
    remaining /= 0.5;
  }
  filters.push(`atempo=${remaining.toFixed(4)}`);
  return filters;
}

function buildColorFilters(clip) {
  const filters = [];
  const adj = clip.colorAdjustments || {};
  const brightness = Number(adj.brightness || 0); // -1..1
  const contrast = Number(adj.contrast ?? 1); // 0..2
  const saturation = Number(adj.saturation ?? 1); // 0..2
  const exposure = Number(adj.exposure || 0); // -1..1

  const effectiveBrightness = Math.max(-1, Math.min(1, brightness * 0.5 + exposure * 0.35));
  const effectiveContrast = Math.max(0.2, Math.min(2.5, contrast));
  const effectiveSaturation = Math.max(0, Math.min(3, saturation));

  const preset = clip.filterPreset || 'none';
  if (
    Math.abs(effectiveBrightness) > 0.01 ||
    Math.abs(effectiveContrast - 1) > 0.01 ||
    Math.abs(effectiveSaturation - 1) > 0.01
  ) {
    filters.push(
      `eq=brightness=${effectiveBrightness.toFixed(3)}:contrast=${effectiveContrast.toFixed(3)}:saturation=${effectiveSaturation.toFixed(3)}`
    );
  }

  switch (preset) {
    case 'bw':
      filters.push('hue=s=0');
      break;
    case 'vintage':
      filters.push('colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131');
      break;
    case 'cinematic':
      filters.push('eq=contrast=1.15:saturation=0.9:brightness=-0.03');
      break;
    case 'vivid':
      filters.push('eq=contrast=1.12:saturation=1.45');
      break;
    case 'cool':
      filters.push('colorbalance=bs=0.12:bm=0.08:rs=-0.06');
      break;
    case 'warm':
      filters.push('colorbalance=rs=0.12:rm=0.08:bs=-0.08');
      break;
    default:
      break;
  }

  return filters;
}

function buildRotationFilters(clip) {
  const filters = [];
  const rot = ((Number(clip.rotation || 0) % 360) + 360) % 360;
  if (rot === 90) filters.push('transpose=1');
  else if (rot === 180) filters.push('transpose=1,transpose=1');
  else if (rot === 270) filters.push('transpose=2');
  if (clip.flipHorizontal) filters.push('hflip');
  if (clip.flipVertical) filters.push('vflip');
  if (clip.isReversed) filters.push('reverse');
  return filters;
}

function escapeDrawtext(text) {
  return String(text || '')
    .replace(/\\/g, '\\\\')
    .replace(/:/g, '\\:')
    .replace(/'/g, "\\'")
    .replace(/\n/g, '\\n');
}

function hexToFfmpegColor(hex, opacity = 1) {
  const clean = String(hex || '#FFFFFF').replace('#', '').trim();
  let rgb = 'FFFFFF';
  if (clean.length === 8) {
    // Flutter ARGB hex (AARRGGBB) -> RRGGBB
    rgb = clean.slice(2, 8);
  } else if (clean.length === 6) {
    rgb = clean;
  }
  const alpha = Math.max(0, Math.min(1, Number(opacity)));
  return `0x${rgb}@${alpha.toFixed(2)}`;
}

function computeProjectDuration(project) {
  let maxEnd = 0;
  for (const track of project.tracks || []) {
    if (track.isHidden) continue;
    for (const clip of track.clips || []) {
      const start = Number(clip.startTime || 0);
      const dur = Number(clip.duration || 0);
      if (start + dur > maxEnd) maxEnd = start + dur;
    }
  }
  return Math.max(1.0, maxEnd);
}

/**
 * Compiles a CutFlow project JSON + exportSettings into FFmpeg CLI arguments.
 */
function buildFfmpegArgs({ project, exportSettings = {}, assetMap = {}, outputPath }) {
  const aspectRatio = project.aspectRatio || '16:9';
  const resolution = exportSettings.resolution || '1080p';
  const fps = Number(exportSettings.fps || 30);
  const format = (exportSettings.format || 'mp4').toLowerCase();
  const quality = (exportSettings.quality || 'high').toLowerCase();

  const { width, height } = resolveDimensions(aspectRatio, resolution);
  const totalDuration = computeProjectDuration(project);

  const inputs = [];
  const filterParts = [];

  // Base black canvas
  filterParts.push(
    `color=c=black:s=${width}x${height}:d=${totalDuration.toFixed(3)}:r=${fps},format=rgba[base0]`
  );

  let currentVideoLabel = 'base0';
  let stageIndex = 1;
  const audioLabels = [];

  const tracks = Array.isArray(project.tracks) ? project.tracks : [];

  // 1. Visual tracks: video first, then image overlays
  const visualTracks = tracks.filter(
    (t) => !t.isHidden && (t.type === 'video' || t.type === 'image')
  );

  for (const track of visualTracks) {
    const clips = [...(track.clips || [])].sort(
      (a, b) => Number(a.startTime || 0) - Number(b.startTime || 0)
    );

    for (const clip of clips) {
      const startTime = Math.max(0, Number(clip.startTime || 0));
      const duration = Math.max(0.1, Number(clip.duration || 1));
      const trimStart = Math.max(0, Number(clip.trimStart || 0));
      const speed = Math.max(0.25, Math.min(4.0, Number(clip.speed || 1.0)));
      const endTime = startTime + duration;
      const opacity = Math.max(0, Math.min(1, Number(clip.opacity ?? 1.0)));

      const assetPath = clip.mediaId ? assetMap[clip.mediaId] : null;
      const clipLabel = `vclip_${stageIndex}`;
      const chain = [];

      if (assetPath) {
        const inputIdx = inputs.length;
        if (track.type === 'image' || clip.type === 'image') {
          inputs.push('-loop', '1', '-t', duration.toFixed(3), '-i', assetPath);
          chain.push(`[${inputIdx}:v]fps=${fps}`);
        } else {
          inputs.push('-i', assetPath);
          const sourceDur = duration * speed;
          chain.push(
            `[${inputIdx}:v]trim=start=${trimStart.toFixed(3)}:duration=${sourceDur.toFixed(3)},setpts=(PTS-STARTPTS)/${speed.toFixed(4)},fps=${fps}`
          );

          // Extract audio if video clip is not muted and track is not muted
          const volume = clip.isMuted || track.isMuted ? 0 : Number(clip.volume ?? 1.0);
          if (volume > 0 && clip.hasAudio !== false) {
            const aLabel = `vaud_${stageIndex}`;
            const atempo = buildAtempoChain(speed);
            const delayMs = Math.round(startTime * 1000);
            const aFilters = [
              `atrim=start=${trimStart.toFixed(3)}:duration=${sourceDur.toFixed(3)}`,
              'asetpts=PTS-STARTPTS',
              ...atempo,
              ...(clip.noiseReduction ? ['afftdn=nf=-25'] : []),
              ...(Number(clip.audioFadeIn || 0) > 0.05
                ? [`afade=t=in:st=0:d=${Number(clip.audioFadeIn).toFixed(2)}`]
                : []),
              ...(Number(clip.audioFadeOut || 0) > 0.05
                ? [
                    `afade=t=out:st=${Math.max(0, duration - Number(clip.audioFadeOut)).toFixed(2)}:d=${Number(clip.audioFadeOut).toFixed(2)}`,
                  ]
                : []),
              `volume=${volume.toFixed(3)}`,
              `adelay=${delayMs}|${delayMs}`,
            ];
            filterParts.push(`[${inputIdx}:a]${aFilters.join(',')}[${aLabel}]`);
            audioLabels.push(`[${aLabel}]`);
          }
        }
      } else {
        // Synthetic / demo clip color block so projects without uploaded files still render cleanly
        const demoColor = hexToFfmpegColor(clip.demoColor || '#2D4BFF', 1.0).split('@')[0];
        chain.push(
          `color=c=${demoColor}:s=${width}x${height}:d=${duration.toFixed(3)}:r=${fps}`
        );
      }

      // Rotation & flip
      chain.push(...buildRotationFilters(clip));

      // Color adjustments & filter presets
      chain.push(...buildColorFilters(clip));

      // Chroma Key (Green/Blue Screen)
      if (clip.chromaKeyEnabled) {
        const keyColor = hexToFfmpegColor(clip.chromaKeyColor || '#00FF00', 1.0).split('@')[0];
        const sim = Math.max(0.05, Math.min(0.6, Number(clip.chromaKeySimilarity ?? 0.2)));
        const blend = Math.max(0.0, Math.min(0.4, Number(clip.chromaKeyBlend ?? 0.1)));
        chain.push(`chromakey=${keyColor}:${sim.toFixed(2)}:${blend.toFixed(2)}`);
      }

      // Scale and fit to project canvas
      const scale = Math.max(0.1, Math.min(3.0, Number(clip.scale ?? 1.0)));
      if (track.type === 'image' || clip.type === 'image') {
        const targetW = ensureEven(Math.max(32, width * 0.45 * scale));
        const targetH = ensureEven(Math.max(32, height * 0.45 * scale));
        chain.push(
          `scale=${targetW}:${targetH}:force_original_aspect_ratio=decrease`,
          'format=rgba'
        );
      } else {
        chain.push(
          `scale=${width}:${height}:force_original_aspect_ratio=decrease`,
          `pad=${width}:${height}:(ow-iw)/2:(oh-ih)/2:black`,
          'format=rgba'
        );
      }

      if (opacity < 0.99) {
        chain.push(`colorchannelmixer=aa=${opacity.toFixed(3)}`);
      }

      // Transitions (fade-in / fade-out / crossfade)
      const transDur = Math.min(duration / 2, Number(clip.transitionDuration || 0.5));
      if (clip.transitionIn && clip.transitionIn !== 'none' && transDur > 0.05) {
        chain.push(`fade=t=in:st=0:d=${transDur.toFixed(3)}:alpha=1`);
      }
      if (clip.transitionOut && clip.transitionOut !== 'none' && transDur > 0.05) {
        const fadeOutStart = Math.max(0, duration - transDur);
        chain.push(`fade=t=out:st=${fadeOutStart.toFixed(3)}:d=${transDur.toFixed(3)}:alpha=1`);
      }

      // Shift clip PTS to its startTime on the timeline
      chain.push(`setpts=PTS+${startTime.toFixed(3)}/TB`);

      filterParts.push(`${chain.join(',')}[${clipLabel}]`);

      const nextLabel = `base${stageIndex}`;
      const posX =
        track.type === 'image' || clip.type === 'image'
          ? `(${width}*${Number(clip.posX ?? 0.5).toFixed(3)}-overlay_w/2)`
          : '0';
      const posY =
        track.type === 'image' || clip.type === 'image'
          ? `(${height}*${Number(clip.posY ?? 0.5).toFixed(3)}-overlay_h/2)`
          : '0';

      filterParts.push(
        `[${currentVideoLabel}][${clipLabel}]overlay=x=${posX}:y=${posY}:enable='between(t,${startTime.toFixed(3)},${endTime.toFixed(3)})':eof_action=pass[${nextLabel}]`
      );
      currentVideoLabel = nextLabel;
      stageIndex++;
    }
  }

  // 2. Text / Subtitle tracks
  const textTracks = tracks.filter((t) => !t.isHidden && t.type === 'text');
  for (const track of textTracks) {
    for (const clip of track.clips || []) {
      const text = escapeDrawtext(clip.text || clip.name || '');
      if (!text) continue;

      const startTime = Math.max(0, Number(clip.startTime || 0));
      const duration = Math.max(0.1, Number(clip.duration || 2));
      const endTime = startTime + duration;
      const fontSize = Math.max(16, Math.round((Number(clip.fontSize || 36) / 720) * height));
      const fontColor = hexToFfmpegColor(clip.textColor || '#FFFFFF', clip.opacity ?? 1.0);
      const posX = Number(clip.posX ?? 0.5);
      const posY = Number(clip.posY ?? 0.8);

      const xExpr = `(w*${posX.toFixed(3)}-text_w/2)`;
      let yExpr = `(h*${posY.toFixed(3)}-text_h/2)`;
      if (clip.textAnimation === 'slideUp') {
        yExpr = `(h*${posY.toFixed(3)}-text_h/2)+max(0,(1-(t-${startTime.toFixed(3)})/0.4)*40)`;
      }

      const drawOpts = [
        `text='${text}'`,
        `fontsize=${fontSize}`,
        `fontcolor=${fontColor}`,
        `x=${xExpr}`,
        `y=${yExpr}`,
        `enable='between(t,${startTime.toFixed(3)},${endTime.toFixed(3)})'`,
      ];

      if (clip.backgroundColor && clip.backgroundColor !== 'transparent') {
        const bgColor = hexToFfmpegColor(clip.backgroundColor, 0.72);
        drawOpts.push('box=1', `boxcolor=${bgColor}`, 'boxborderw=14');
      }

      const nextLabel = `base${stageIndex}`;
      filterParts.push(`[${currentVideoLabel}]drawtext=${drawOpts.join(':')}[${nextLabel}]`);
      currentVideoLabel = nextLabel;
      stageIndex++;
    }
  }

  // 3. Dedicated Audio tracks
  const audioTracks = tracks.filter((t) => !t.isMuted && t.type === 'audio');
  for (const track of audioTracks) {
    for (const clip of track.clips || []) {
      if (clip.isMuted) continue;
      const assetPath = clip.mediaId ? assetMap[clip.mediaId] : null;
      if (!assetPath) continue;

      const startTime = Math.max(0, Number(clip.startTime || 0));
      const duration = Math.max(0.1, Number(clip.duration || 1));
      const trimStart = Math.max(0, Number(clip.trimStart || 0));
      const speed = Math.max(0.25, Math.min(4.0, Number(clip.speed || 1.0)));
      const volume = Math.max(0, Math.min(2.0, Number(clip.volume ?? 1.0)));
      const sourceDur = duration * speed;
      const delayMs = Math.round(startTime * 1000);

      const inputIdx = inputs.length;
      inputs.push('-i', assetPath);

      const aLabel = `aud_${stageIndex}`;
      const aFilters = [
        `atrim=start=${trimStart.toFixed(3)}:duration=${sourceDur.toFixed(3)}`,
        'asetpts=PTS-STARTPTS',
        ...buildAtempoChain(speed),
        ...(clip.noiseReduction ? ['afftdn=nf=-25'] : []),
        ...(Number(clip.audioFadeIn || 0) > 0.05
          ? [`afade=t=in:st=0:d=${Number(clip.audioFadeIn).toFixed(2)}`]
          : []),
        ...(Number(clip.audioFadeOut || 0) > 0.05
          ? [
              `afade=t=out:st=${Math.max(0, duration - Number(clip.audioFadeOut)).toFixed(2)}:d=${Number(clip.audioFadeOut).toFixed(2)}`,
            ]
          : []),
        `volume=${volume.toFixed(3)}`,
        `adelay=${delayMs}|${delayMs}`,
      ];
      filterParts.push(`[${inputIdx}:a]${aFilters.join(',')}[${aLabel}]`);
      audioLabels.push(`[${aLabel}]`);
      stageIndex++;
    }
  }

  // Finalize video format
  filterParts.push(`[${currentVideoLabel}]format=yuv420p[vout]`);

  // Finalize audio mix or silent track
  if (audioLabels.length > 0) {
    filterParts.push(
      `${audioLabels.join('')}amix=inputs=${audioLabels.length}:duration=longest:dropout_transition=0,atrim=0:${totalDuration.toFixed(3)}[aout]`
    );
  } else {
    filterParts.push(
      `anullsrc=r=44100:cl=stereo,atrim=0:${totalDuration.toFixed(3)}[aout]`
    );
  }

  const crfMap = {
    mp4: { low: '28', medium: '23', high: '18' },
    webm: { low: '36', medium: '30', high: '24' },
  };
  const crf = (crfMap[format] || crfMap.mp4)[quality] || '20';

  const codecArgs =
    format === 'webm'
      ? ['-c:v', 'libvpx-vp9', '-crf', crf, '-b:v', '0', '-c:a', 'libopus']
      : [
          '-c:v',
          'libx264',
          '-preset',
          'fast',
          '-crf',
          crf,
          '-pix_fmt',
          'yuv420p',
          '-c:a',
          'aac',
          '-b:a',
          '192k',
          '-movflags',
          '+faststart',
        ];

  const args = [
    '-y',
    ...inputs,
    '-filter_complex',
    filterParts.join(';'),
    '-map',
    '[vout]',
    '-map',
    '[aout]',
    '-r',
    String(fps),
    '-t',
    totalDuration.toFixed(3),
    ...codecArgs,
    outputPath,
  ];

  return {
    binary: getFfmpegBinary(),
    args,
    totalDuration,
    width,
    height,
    format,
    fps,
  };
}

module.exports = {
  getFfmpegBinary,
  resolveDimensions,
  buildAtempoChain,
  computeProjectDuration,
  buildFfmpegArgs,
};
