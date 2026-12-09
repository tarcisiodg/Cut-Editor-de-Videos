import 'dart:math';
import 'package:flutter/material.dart';

String generateId() {
  final rnd = Random();
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
}

enum TimeScaleUnit {
  seconds('1s', 'Segundos (1s)', 1.0, 56.0),
  tenths('0.1s', 'Décimos (0.1s)', 0.1, 220.0),
  hundredths('0.01s', 'Centésimos (0.01s)', 0.01, 650.0),
  milliseconds('1ms', 'Milésimos (0.001s)', 0.001, 1200.0);

  const TimeScaleUnit(this.shortLabel, this.label, this.stepSeconds, this.defaultPps);
  final String shortLabel;
  final String label;
  final double stepSeconds;
  final double defaultPps;
}

class TimelineMarker {
  const TimelineMarker({
    required this.id,
    required this.time,
    required this.label,
    this.colorHex = '#F59E0B',
  });

  final String id;
  final double time;
  final String label;
  final String colorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time,
        'label': label,
        'colorHex': colorHex,
      };

  factory TimelineMarker.fromJson(Map<String, dynamic> json) => TimelineMarker(
        id: json['id'] as String? ?? generateId(),
        time: (json['time'] as num?)?.toDouble() ?? 0.0,
        label: json['label'] as String? ?? 'Marcador',
        colorHex: json['colorHex'] as String? ?? '#F59E0B',
      );
}

enum AspectRatioPreset {
  landscape16x9('16:9', 'YouTube / Desktop', 16 / 9),
  portrait9x16('9:16', 'Reels / TikTok', 9 / 16),
  square1x1('1:1', 'Feed / Quadrado', 1.0);

  const AspectRatioPreset(this.code, this.label, this.ratio);
  final String code;
  final String label;
  final double ratio;

  static AspectRatioPreset fromCode(String code) {
    return AspectRatioPreset.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AspectRatioPreset.landscape16x9,
    );
  }
}

enum TrackType {
  video('video', 'Vídeo'),
  image('image', 'Sobreposição'),
  text('text', 'Texto'),
  audio('audio', 'Áudio');

  const TrackType(this.code, this.label);
  final String code;
  final String label;

  static TrackType fromCode(String code) {
    return TrackType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => TrackType.video,
    );
  }
}

enum FilterPreset {
  none('none', 'Original'),
  cinematic('cinematic', 'Cinematográfico'),
  vintage('vintage', 'Vintage'),
  bw('bw', 'P&B'),
  vivid('vivid', 'Vívido'),
  cool('cool', 'Frio'),
  warm('warm', 'Quente');

  const FilterPreset(this.code, this.label);
  final String code;
  final String label;

  static FilterPreset fromCode(String code) {
    return FilterPreset.values.firstWhere(
      (e) => e.code == code,
      orElse: () => FilterPreset.none,
    );
  }
}

enum TransitionType {
  none('none', 'Nenhuma'),
  crossfade('crossfade', 'Crossfade'),
  fadeBlack('fadeBlack', 'Fade Preto'),
  slideLeft('slideLeft', 'Deslizar'),
  zoomIn('zoomIn', 'Zoom');

  const TransitionType(this.code, this.label);
  final String code;
  final String label;

  static TransitionType fromCode(String code) {
    return TransitionType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => TransitionType.none,
    );
  }
}

enum TextAnimationType {
  none('none', 'Nenhuma'),
  fade('fade', 'Fade'),
  slideUp('slideUp', 'Subir'),
  pop('pop', 'Pop'),
  typewriter('typewriter', 'Digitação');

  const TextAnimationType(this.code, this.label);
  final String code;
  final String label;

  static TextAnimationType fromCode(String code) {
    return TextAnimationType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => TextAnimationType.none,
    );
  }
}

enum MaskShape {
  none('none', 'Sem Máscara'),
  rounded('rounded', 'Arredondado'),
  circle('circle', 'Círculo'),
  splitLeft('splitLeft', 'Tela Dividida (Esq)'),
  splitRight('splitRight', 'Tela Dividida (Dir)');

  const MaskShape(this.code, this.label);
  final String code;
  final String label;

  static MaskShape fromCode(String code) {
    return MaskShape.values.firstWhere(
      (e) => e.code == code,
      orElse: () => MaskShape.none,
    );
  }
}

class ClipKeyframe {
  const ClipKeyframe({
    required this.time,
    required this.posX,
    required this.posY,
    required this.scale,
    required this.rotation,
    required this.opacity,
  });

  final double time; // seconds relative to clip start
  final double posX;
  final double posY;
  final double scale;
  final double rotation;
  final double opacity;

  Map<String, dynamic> toJson() => {
        'time': time,
        'posX': posX,
        'posY': posY,
        'scale': scale,
        'rotation': rotation,
        'opacity': opacity,
      };

  factory ClipKeyframe.fromJson(Map<String, dynamic> json) {
    return ClipKeyframe(
      time: (json['time'] as num?)?.toDouble() ?? 0.0,
      posX: (json['posX'] as num?)?.toDouble() ?? 0.5,
      posY: (json['posY'] as num?)?.toDouble() ?? 0.5,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

List<double> generateDemoWaveform(int seed, {int bars = 44}) {
  final rnd = Random(seed);
  return List.generate(bars, (i) {
    final wave = 0.25 + 0.55 * sin(i * 0.42 + seed).abs();
    final jitter = rnd.nextDouble() * 0.25;
    return (wave + jitter).clamp(0.1, 1.0);
  });
}

class ColorAdjustments {
  const ColorAdjustments({
    this.brightness = 0.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.exposure = 0.0,
  });

  final double brightness; // -1.0 .. 1.0
  final double contrast; // 0.2 .. 2.0
  final double saturation; // 0.0 .. 2.0
  final double exposure; // -1.0 .. 1.0

  ColorAdjustments copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? exposure,
  }) {
    return ColorAdjustments(
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      exposure: exposure ?? this.exposure,
    );
  }

  Map<String, dynamic> toJson() => {
        'brightness': brightness,
        'contrast': contrast,
        'saturation': saturation,
        'exposure': exposure,
      };

  factory ColorAdjustments.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ColorAdjustments();
    return ColorAdjustments(
      brightness: (json['brightness'] as num?)?.toDouble() ?? 0.0,
      contrast: (json['contrast'] as num?)?.toDouble() ?? 1.0,
      saturation: (json['saturation'] as num?)?.toDouble() ?? 1.0,
      exposure: (json['exposure'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Builds a 4x5 Flutter ColorFilter matrix combining preset + adjustments.
  List<double> buildColorMatrix(FilterPreset preset) {
    double c = contrast;
    double s = saturation;
    double b = (brightness * 80.0) + (exposure * 60.0);
    double rScale = 1.0;
    double gScale = 1.0;
    double bScale = 1.0;

    switch (preset) {
      case FilterPreset.bw:
        s = 0.0;
        break;
      case FilterPreset.vintage:
        s *= 0.65;
        rScale = 1.12;
        gScale = 1.02;
        bScale = 0.82;
        break;
      case FilterPreset.cinematic:
        c *= 1.15;
        s *= 0.88;
        b -= 8;
        bScale = 1.06;
        break;
      case FilterPreset.vivid:
        c *= 1.12;
        s *= 1.45;
        break;
      case FilterPreset.cool:
        rScale = 0.92;
        bScale = 1.15;
        break;
      case FilterPreset.warm:
        rScale = 1.14;
        gScale = 1.03;
        bScale = 0.88;
        break;
      case FilterPreset.none:
        break;
    }

    const lumR = 0.2126;
    const lumG = 0.7152;
    const lumB = 0.0722;

    final invS = 1.0 - s;
    final t = (1.0 - c) * 128.0 + b;

    return <double>[
      (invS * lumR + s) * c * rScale,
      (invS * lumG) * c * rScale,
      (invS * lumB) * c * rScale,
      0,
      t,
      (invS * lumR) * c * gScale,
      (invS * lumG + s) * c * gScale,
      (invS * lumB) * c * gScale,
      0,
      t,
      (invS * lumR) * c * bScale,
      (invS * lumG) * c * bScale,
      (invS * lumB + s) * c * bScale,
      0,
      t,
      0,
      0,
      0,
      1,
      0,
    ];
  }
}

class MediaAsset {
  const MediaAsset({
    required this.id,
    required this.name,
    required this.type,
    required this.duration,
    this.localPath,
    this.demoColor = '#2563EB',
    this.subtitle = '',
    this.thumbnailUrl,
    this.waveform = const [],
  });

  final String id;
  final String name;
  final TrackType type;
  final double duration;
  final String? localPath;
  final String demoColor;
  final String subtitle;
  final String? thumbnailUrl;
  final List<double> waveform;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.code,
        'duration': duration,
        'localPath': localPath,
        'demoColor': demoColor,
        'subtitle': subtitle,
        'thumbnailUrl': thumbnailUrl,
        'waveform': waveform,
      };

  factory MediaAsset.fromJson(Map<String, dynamic> json) {
    return MediaAsset(
      id: json['id'] as String? ?? generateId(),
      name: json['name'] as String? ?? 'Mídia',
      type: TrackType.fromCode(json['type'] as String? ?? 'video'),
      duration: (json['duration'] as num?)?.toDouble() ?? 5.0,
      localPath: json['localPath'] as String?,
      demoColor: json['demoColor'] as String? ?? '#2563EB',
      subtitle: json['subtitle'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String?,
      waveform: (json['waveform'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }
}

class TimelineClip {
  const TimelineClip({
    required this.id,
    required this.name,
    required this.type,
    required this.startTime,
    required this.duration,
    this.mediaId,
    this.localPath,
    this.sourceDuration = 10.0,
    this.trimStart = 0.0,
    this.speed = 1.0,
    this.volume = 1.0,
    this.isMuted = false,
    this.rotation = 0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.isReversed = false,
    this.opacity = 1.0,
    this.scale = 1.0,
    this.posX = 0.5,
    this.posY = 0.5,
    this.colorAdjustments = const ColorAdjustments(),
    this.filterPreset = FilterPreset.none,
    this.transitionIn = TransitionType.none,
    this.transitionOut = TransitionType.none,
    this.transitionDuration = 0.5,
    this.text = '',
    this.fontSize = 36.0,
    this.textColor = '#FFFFFF',
    this.backgroundColor = 'transparent',
    this.textAnimation = TextAnimationType.none,
    this.fontBold = true,
    this.fontItalic = false,
    this.letterSpacing = 0.0,
    this.textStroke = false,
    this.textAlign = 'center',
    this.stickerIcon,
    this.demoColor = '#2563EB',
    this.keyframes = const [],
    this.chromaKeyEnabled = false,
    this.chromaKeyColor = '#00FF00',
    this.chromaKeySimilarity = 0.22,
    this.chromaKeyBlend = 0.1,
    this.maskShape = MaskShape.none,
    this.audioFadeIn = 0.0,
    this.audioFadeOut = 0.0,
    this.audioBass = 0.0,
    this.audioTreble = 0.0,
    this.noiseReduction = false,
    this.waveform = const [],
    this.thumbnailUrl,
  });

  final String id;
  final String name;
  final TrackType type;
  final String? mediaId;
  final String? localPath;
  final double startTime;
  final double duration;
  final double sourceDuration;
  final double trimStart;
  final double speed;
  final double volume;
  final bool isMuted;
  final int rotation; // 0, 90, 180, 270
  final bool flipHorizontal;
  final bool flipVertical;
  final bool isReversed;
  final double opacity;
  final double scale;
  final double posX; // 0.0 .. 1.0
  final double posY; // 0.0 .. 1.0
  final ColorAdjustments colorAdjustments;
  final FilterPreset filterPreset;
  final TransitionType transitionIn;
  final TransitionType transitionOut;
  final double transitionDuration;

  // Text / Sticker properties
  final String text;
  final double fontSize;
  final String textColor;
  final String backgroundColor;
  final TextAnimationType textAnimation;
  final bool fontBold;
  final bool fontItalic;
  final double letterSpacing;
  final bool textStroke;
  final String textAlign; // 'left' | 'center' | 'right'
  final String? stickerIcon;
  final String demoColor;

  // Pro Studio properties (Keyframes, Chroma Key, Masks, Audio Studio, Waveform)
  final List<ClipKeyframe> keyframes;
  final bool chromaKeyEnabled;
  final String chromaKeyColor;
  final double chromaKeySimilarity;
  final double chromaKeyBlend;
  final MaskShape maskShape;
  final double audioFadeIn;
  final double audioFadeOut;
  final double audioBass; // -12..+12 dB
  final double audioTreble; // -12..+12 dB
  final bool noiseReduction;
  final List<double> waveform;
  final String? thumbnailUrl;

  double get endTime => startTime + duration;

  /// Samples interpolated keyframe values at [localTime] (seconds from clip start).
  ({double posX, double posY, double scale, double rotation, double opacity})
      sampleTransformAt(double localTime) {
    if (keyframes.isEmpty) {
      return (
        posX: posX,
        posY: posY,
        scale: scale,
        rotation: rotation.toDouble(),
        opacity: opacity,
      );
    }
    final sorted = [...keyframes]..sort((a, b) => a.time.compareTo(b.time));
    if (localTime <= sorted.first.time) {
      final k = sorted.first;
      return (
        posX: k.posX,
        posY: k.posY,
        scale: k.scale,
        rotation: k.rotation,
        opacity: k.opacity,
      );
    }
    if (localTime >= sorted.last.time) {
      final k = sorted.last;
      return (
        posX: k.posX,
        posY: k.posY,
        scale: k.scale,
        rotation: k.rotation,
        opacity: k.opacity,
      );
    }
    for (int i = 0; i < sorted.length - 1; i++) {
      final a = sorted[i];
      final b = sorted[i + 1];
      if (localTime >= a.time && localTime <= b.time) {
        final span = (b.time - a.time).abs();
        final t = span < 0.0001 ? 0.0 : ((localTime - a.time) / span).clamp(0.0, 1.0);
        return (
          posX: a.posX + (b.posX - a.posX) * t,
          posY: a.posY + (b.posY - a.posY) * t,
          scale: a.scale + (b.scale - a.scale) * t,
          rotation: a.rotation + (b.rotation - a.rotation) * t,
          opacity: a.opacity + (b.opacity - a.opacity) * t,
        );
      }
    }
    return (
      posX: posX,
      posY: posY,
      scale: scale,
      rotation: rotation.toDouble(),
      opacity: opacity,
    );
  }

  TimelineClip copyWith({
    String? id,
    String? name,
    TrackType? type,
    String? mediaId,
    String? localPath,
    double? startTime,
    double? duration,
    double? sourceDuration,
    double? trimStart,
    double? speed,
    double? volume,
    bool? isMuted,
    int? rotation,
    bool? flipHorizontal,
    bool? flipVertical,
    bool? isReversed,
    double? opacity,
    double? scale,
    double? posX,
    double? posY,
    ColorAdjustments? colorAdjustments,
    FilterPreset? filterPreset,
    TransitionType? transitionIn,
    TransitionType? transitionOut,
    double? transitionDuration,
    String? text,
    double? fontSize,
    String? textColor,
    String? backgroundColor,
    TextAnimationType? textAnimation,
    bool? fontBold,
    bool? fontItalic,
    double? letterSpacing,
    bool? textStroke,
    String? textAlign,
    String? stickerIcon,
    String? demoColor,
    List<ClipKeyframe>? keyframes,
    bool? chromaKeyEnabled,
    String? chromaKeyColor,
    double? chromaKeySimilarity,
    double? chromaKeyBlend,
    MaskShape? maskShape,
    double? audioFadeIn,
    double? audioFadeOut,
    double? audioBass,
    double? audioTreble,
    bool? noiseReduction,
    List<double>? waveform,
    String? thumbnailUrl,
  }) {
    return TimelineClip(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      mediaId: mediaId ?? this.mediaId,
      localPath: localPath ?? this.localPath,
      startTime: startTime ?? this.startTime,
      duration: duration ?? this.duration,
      sourceDuration: sourceDuration ?? this.sourceDuration,
      trimStart: trimStart ?? this.trimStart,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      rotation: rotation ?? this.rotation,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      isReversed: isReversed ?? this.isReversed,
      opacity: opacity ?? this.opacity,
      scale: scale ?? this.scale,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      colorAdjustments: colorAdjustments ?? this.colorAdjustments,
      filterPreset: filterPreset ?? this.filterPreset,
      transitionIn: transitionIn ?? this.transitionIn,
      transitionOut: transitionOut ?? this.transitionOut,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      text: text ?? this.text,
      fontSize: fontSize ?? this.fontSize,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      textAnimation: textAnimation ?? this.textAnimation,
      fontBold: fontBold ?? this.fontBold,
      fontItalic: fontItalic ?? this.fontItalic,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      textStroke: textStroke ?? this.textStroke,
      textAlign: textAlign ?? this.textAlign,
      stickerIcon: stickerIcon ?? this.stickerIcon,
      demoColor: demoColor ?? this.demoColor,
      keyframes: keyframes ?? this.keyframes,
      chromaKeyEnabled: chromaKeyEnabled ?? this.chromaKeyEnabled,
      chromaKeyColor: chromaKeyColor ?? this.chromaKeyColor,
      chromaKeySimilarity: chromaKeySimilarity ?? this.chromaKeySimilarity,
      chromaKeyBlend: chromaKeyBlend ?? this.chromaKeyBlend,
      maskShape: maskShape ?? this.maskShape,
      audioFadeIn: audioFadeIn ?? this.audioFadeIn,
      audioFadeOut: audioFadeOut ?? this.audioFadeOut,
      audioBass: audioBass ?? this.audioBass,
      audioTreble: audioTreble ?? this.audioTreble,
      noiseReduction: noiseReduction ?? this.noiseReduction,
      waveform: waveform ?? this.waveform,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.code,
        'mediaId': mediaId,
        'localPath': localPath,
        'startTime': startTime,
        'duration': duration,
        'sourceDuration': sourceDuration,
        'trimStart': trimStart,
        'speed': speed,
        'volume': volume,
        'isMuted': isMuted,
        'rotation': rotation,
        'flipHorizontal': flipHorizontal,
        'flipVertical': flipVertical,
        'isReversed': isReversed,
        'opacity': opacity,
        'scale': scale,
        'posX': posX,
        'posY': posY,
        'colorAdjustments': colorAdjustments.toJson(),
        'filterPreset': filterPreset.code,
        'transitionIn': transitionIn.code,
        'transitionOut': transitionOut.code,
        'transitionDuration': transitionDuration,
        'text': text,
        'fontSize': fontSize,
        'textColor': textColor,
        'backgroundColor': backgroundColor,
        'textAnimation': textAnimation.code,
        'fontBold': fontBold,
        'fontItalic': fontItalic,
        'letterSpacing': letterSpacing,
        'textStroke': textStroke,
        'textAlign': textAlign,
        'stickerIcon': stickerIcon,
        'demoColor': demoColor,
        'keyframes': keyframes.map((k) => k.toJson()).toList(),
        'chromaKeyEnabled': chromaKeyEnabled,
        'chromaKeyColor': chromaKeyColor,
        'chromaKeySimilarity': chromaKeySimilarity,
        'chromaKeyBlend': chromaKeyBlend,
        'maskShape': maskShape.code,
        'audioFadeIn': audioFadeIn,
        'audioFadeOut': audioFadeOut,
        'audioBass': audioBass,
        'audioTreble': audioTreble,
        'noiseReduction': noiseReduction,
        'waveform': waveform,
        'thumbnailUrl': thumbnailUrl,
      };

  factory TimelineClip.fromJson(Map<String, dynamic> json) {
    return TimelineClip(
      id: json['id'] as String? ?? generateId(),
      name: json['name'] as String? ?? 'Clipe',
      type: TrackType.fromCode(json['type'] as String? ?? 'video'),
      mediaId: json['mediaId'] as String?,
      localPath: json['localPath'] as String?,
      startTime: (json['startTime'] as num?)?.toDouble() ?? 0.0,
      duration: (json['duration'] as num?)?.toDouble() ?? 3.0,
      sourceDuration: (json['sourceDuration'] as num?)?.toDouble() ?? 10.0,
      trimStart: (json['trimStart'] as num?)?.toDouble() ?? 0.0,
      speed: (json['speed'] as num?)?.toDouble() ?? 1.0,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      isMuted: json['isMuted'] as bool? ?? false,
      rotation: (json['rotation'] as num?)?.toInt() ?? 0,
      flipHorizontal: json['flipHorizontal'] as bool? ?? false,
      flipVertical: json['flipVertical'] as bool? ?? false,
      isReversed: json['isReversed'] as bool? ?? false,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      posX: (json['posX'] as num?)?.toDouble() ?? 0.5,
      posY: (json['posY'] as num?)?.toDouble() ?? 0.5,
      colorAdjustments: ColorAdjustments.fromJson(
        json['colorAdjustments'] as Map<String, dynamic>?,
      ),
      filterPreset: FilterPreset.fromCode(json['filterPreset'] as String? ?? 'none'),
      transitionIn: TransitionType.fromCode(json['transitionIn'] as String? ?? 'none'),
      transitionOut: TransitionType.fromCode(json['transitionOut'] as String? ?? 'none'),
      transitionDuration: (json['transitionDuration'] as num?)?.toDouble() ?? 0.5,
      text: json['text'] as String? ?? '',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 36.0,
      textColor: json['textColor'] as String? ?? '#FFFFFF',
      backgroundColor: json['backgroundColor'] as String? ?? 'transparent',
      textAnimation: TextAnimationType.fromCode(
        json['textAnimation'] as String? ?? 'none',
      ),
      fontBold: json['fontBold'] as bool? ?? true,
      fontItalic: json['fontItalic'] as bool? ?? false,
      letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
      textStroke: json['textStroke'] as bool? ?? false,
      textAlign: json['textAlign'] as String? ?? 'center',
      stickerIcon: json['stickerIcon'] as String?,
      demoColor: json['demoColor'] as String? ?? '#2563EB',
      keyframes: (json['keyframes'] as List<dynamic>? ?? [])
          .map((e) => ClipKeyframe.fromJson(e as Map<String, dynamic>))
          .toList(),
      chromaKeyEnabled: json['chromaKeyEnabled'] as bool? ?? false,
      chromaKeyColor: json['chromaKeyColor'] as String? ?? '#00FF00',
      chromaKeySimilarity: (json['chromaKeySimilarity'] as num?)?.toDouble() ?? 0.22,
      chromaKeyBlend: (json['chromaKeyBlend'] as num?)?.toDouble() ?? 0.1,
      maskShape: MaskShape.fromCode(json['maskShape'] as String? ?? 'none'),
      audioFadeIn: (json['audioFadeIn'] as num?)?.toDouble() ?? 0.0,
      audioFadeOut: (json['audioFadeOut'] as num?)?.toDouble() ?? 0.0,
      audioBass: (json['audioBass'] as num?)?.toDouble() ?? 0.0,
      audioTreble: (json['audioTreble'] as num?)?.toDouble() ?? 0.0,
      noiseReduction: json['noiseReduction'] as bool? ?? false,
      waveform: (json['waveform'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
      thumbnailUrl: json['thumbnailUrl'] as String?,
    );
  }
}

class TimelineTrack {
  const TimelineTrack({
    required this.id,
    required this.name,
    required this.type,
    this.isMuted = false,
    this.isHidden = false,
    this.clips = const [],
  });

  final String id;
  final String name;
  final TrackType type;
  final bool isMuted;
  final bool isHidden;
  final List<TimelineClip> clips;

  TimelineTrack copyWith({
    String? id,
    String? name,
    TrackType? type,
    bool? isMuted,
    bool? isHidden,
    List<TimelineClip>? clips,
  }) {
    return TimelineTrack(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isMuted: isMuted ?? this.isMuted,
      isHidden: isHidden ?? this.isHidden,
      clips: clips ?? this.clips,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.code,
        'isMuted': isMuted,
        'isHidden': isHidden,
        'clips': clips.map((c) => c.toJson()).toList(),
      };

  factory TimelineTrack.fromJson(Map<String, dynamic> json) {
    final rawClips = (json['clips'] as List<dynamic>? ?? []);
    return TimelineTrack(
      id: json['id'] as String? ?? generateId(),
      name: json['name'] as String? ?? 'Pista',
      type: TrackType.fromCode(json['type'] as String? ?? 'video'),
      isMuted: json['isMuted'] as bool? ?? false,
      isHidden: json['isHidden'] as bool? ?? false,
      clips: rawClips
          .map((e) => TimelineClip.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ExportSettings {
  const ExportSettings({
    this.format = 'mp4',
    this.resolution = '1080p',
    this.fps = 30,
    this.quality = 'high',
  });

  final String format; // 'mp4' | 'webm'
  final String resolution; // '720p' | '1080p' | '4k'
  final int fps; // 24 | 30 | 60
  final String quality; // 'low' | 'medium' | 'high'

  ExportSettings copyWith({
    String? format,
    String? resolution,
    int? fps,
    String? quality,
  }) {
    return ExportSettings(
      format: format ?? this.format,
      resolution: resolution ?? this.resolution,
      fps: fps ?? this.fps,
      quality: quality ?? this.quality,
    );
  }

  Map<String, dynamic> toJson() => {
        'format': format,
        'resolution': resolution,
        'fps': fps,
        'quality': quality,
      };
}

class VideoProject {
  const VideoProject({
    required this.id,
    required this.name,
    required this.aspectRatio,
    required this.tracks,
    required this.mediaBin,
    this.markers = const [],
  });

  final String id;
  final String name;
  final AspectRatioPreset aspectRatio;
  final List<TimelineTrack> tracks;
  final List<MediaAsset> mediaBin;
  final List<TimelineMarker> markers;

  double get totalDuration {
    double maxEnd = 0.0;
    for (final track in tracks) {
      if (track.isHidden) continue;
      for (final clip in track.clips) {
        if (clip.endTime > maxEnd) maxEnd = clip.endTime;
      }
    }
    return maxEnd > 0 ? maxEnd : 10.0;
  }

  VideoProject copyWith({
    String? id,
    String? name,
    AspectRatioPreset? aspectRatio,
    List<TimelineTrack>? tracks,
    List<MediaAsset>? mediaBin,
    List<TimelineMarker>? markers,
  }) {
    return VideoProject(
      id: id ?? this.id,
      name: name ?? this.name,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      tracks: tracks ?? this.tracks,
      mediaBin: mediaBin ?? this.mediaBin,
      markers: markers ?? this.markers,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'aspectRatio': aspectRatio.code,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'mediaBin': mediaBin.map((m) => m.toJson()).toList(),
        'markers': markers.map((m) => m.toJson()).toList(),
      };

  factory VideoProject.fromJson(Map<String, dynamic> json) {
    return VideoProject(
      id: json['id'] as String? ?? generateId(),
      name: json['name'] as String? ?? 'Projeto Sem Título',
      aspectRatio: AspectRatioPreset.fromCode(
        json['aspectRatio'] as String? ?? '16:9',
      ),
      tracks: (json['tracks'] as List<dynamic>? ?? [])
          .map((e) => TimelineTrack.fromJson(e as Map<String, dynamic>))
          .toList(),
      mediaBin: (json['mediaBin'] as List<dynamic>? ?? [])
          .map((e) => MediaAsset.fromJson(e as Map<String, dynamic>))
          .toList(),
      markers: (json['markers'] as List<dynamic>? ?? [])
          .map((e) => TimelineMarker.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

Color parseHexColor(String hex, {Color fallback = Colors.white}) {
  if (hex == 'transparent' || hex.isEmpty) return Colors.transparent;
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    return Color(int.parse('FF$clean', radix: 16));
  }
  if (clean.length == 8) {
    return Color(int.parse(clean, radix: 16));
  }
  return fallback;
}

String formatTimecode(
  double seconds, {
  TimeScaleUnit scale = TimeScaleUnit.seconds,
}) {
  final clamped = seconds < 0 ? 0.0 : seconds;
  final mins = (clamped ~/ 60).toString().padLeft(2, '0');
  final secs = (clamped.floor() % 60).toString().padLeft(2, '0');
  final frac = clamped - clamped.floor();

  switch (scale) {
    case TimeScaleUnit.milliseconds:
      final ms = (frac * 1000).round().clamp(0, 999).toString().padLeft(3, '0');
      return '$mins:$secs.$ms';
    case TimeScaleUnit.hundredths:
      final cs = (frac * 100).round().clamp(0, 99).toString().padLeft(2, '0');
      return '$mins:$secs.$cs';
    case TimeScaleUnit.tenths:
      final ds = (frac * 10).floor().clamp(0, 9).toString();
      return '$mins:$secs.$ds';
    case TimeScaleUnit.seconds:
      final frames = (frac * 30).floor().toString().padLeft(2, '0');
      return '$mins:$secs:$frames';
  }
}
