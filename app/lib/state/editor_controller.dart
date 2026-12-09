import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/editor_models.dart';
import '../services/render_api_client.dart';

class EditorController extends ChangeNotifier {
  EditorController({VideoProject? initialProject})
      : _project = initialProject ?? createDemoProject();

  VideoProject _project;
  String? _selectedClipId;
  TimelineClip? _clipboard;
  double _playhead = 0.0;
  bool _isPlaying = false;
  double _pixelsPerSecond = 56.0;
  TimeScaleUnit _timeScale = TimeScaleUnit.seconds;
  bool _magneticSnap = true;
  Timer? _playbackTimer;

  final List<VideoProject> _undoStack = [];
  final List<VideoProject> _redoStack = [];
  static const int _maxHistory = 40;

  VideoProject get project => _project;
  String? get selectedClipId => _selectedClipId;
  bool get hasClipboard => _clipboard != null;
  double get playhead => _playhead;
  bool get isPlaying => _isPlaying;
  double get pixelsPerSecond => _pixelsPerSecond;
  TimeScaleUnit get timeScale => _timeScale;
  bool get magneticSnap => _magneticSnap;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  TimelineClip? get selectedClip {
    if (_selectedClipId == null) return null;
    for (final track in _project.tracks) {
      for (final clip in track.clips) {
        if (clip.id == _selectedClipId) return clip;
      }
    }
    return null;
  }

  static List<MediaAsset> defaultStockMedia() {
    return const [
      MediaAsset(
        id: 'stock_intro',
        name: 'Abertura Neon',
        type: TrackType.video,
        duration: 4.5,
        demoColor: '#2563EB',
        subtitle: '1080p • 30fps',
      ),
      MediaAsset(
        id: 'stock_city',
        name: 'Cidade Noturna',
        type: TrackType.video,
        duration: 5.0,
        demoColor: '#7C3AED',
        subtitle: '1080p • 60fps',
      ),
      MediaAsset(
        id: 'stock_sunset',
        name: 'Pôr do Sol',
        type: TrackType.video,
        duration: 4.0,
        demoColor: '#EA580C',
        subtitle: '4K • 30fps',
      ),
      MediaAsset(
        id: 'stock_nature',
        name: 'Floresta Drone',
        type: TrackType.video,
        duration: 6.0,
        demoColor: '#059669',
        subtitle: '1080p • 30fps',
      ),
      MediaAsset(
        id: 'stock_beat',
        name: 'Lo-Fi Beat Studio',
        type: TrackType.audio,
        duration: 12.0,
        demoColor: '#10B981',
        subtitle: 'Áudio • 128 BPM',
      ),
      MediaAsset(
        id: 'stock_sfx',
        name: 'Whoosh Transição',
        type: TrackType.audio,
        duration: 1.5,
        demoColor: '#14B8A6',
        subtitle: 'Efeito Sonoro',
      ),
    ];
  }

  static VideoProject createEmptyProject({
    String name = 'Novo Projeto',
    AspectRatioPreset aspectRatio = AspectRatioPreset.landscape16x9,
  }) {
    return VideoProject(
      id: generateId(),
      name: name,
      aspectRatio: aspectRatio,
      mediaBin: defaultStockMedia(),
      tracks: [
        TimelineTrack(id: generateId(), name: 'Vídeo 1', type: TrackType.video),
        TimelineTrack(id: generateId(), name: 'Sobreposição', type: TrackType.image),
        TimelineTrack(id: generateId(), name: 'Texto', type: TrackType.text),
        TimelineTrack(id: generateId(), name: 'Áudio', type: TrackType.audio),
      ],
    );
  }

  static VideoProject createDemoProject({
    AspectRatioPreset aspectRatio = AspectRatioPreset.landscape16x9,
  }) {
    final stock = defaultStockMedia();
    return VideoProject(
      id: generateId(),
      name: 'Projeto Demo CutFlow',
      aspectRatio: aspectRatio,
      mediaBin: stock,
      tracks: [
        TimelineTrack(
          id: 'track_video_1',
          name: 'Vídeo 1',
          type: TrackType.video,
          clips: [
            const TimelineClip(
              id: 'clip_v1',
              name: 'Abertura Neon',
              type: TrackType.video,
              mediaId: 'stock_intro',
              startTime: 0.0,
              duration: 4.0,
              sourceDuration: 4.5,
              demoColor: '#2563EB',
              filterPreset: FilterPreset.cinematic,
              transitionIn: TransitionType.fadeBlack,
              transitionOut: TransitionType.crossfade,
              transitionDuration: 0.6,
            ),
            const TimelineClip(
              id: 'clip_v2',
              name: 'Cidade Noturna',
              type: TrackType.video,
              mediaId: 'stock_city',
              startTime: 4.0,
              duration: 4.5,
              sourceDuration: 5.0,
              demoColor: '#7C3AED',
              filterPreset: FilterPreset.vivid,
              transitionIn: TransitionType.crossfade,
              transitionOut: TransitionType.slideLeft,
              transitionDuration: 0.5,
            ),
            const TimelineClip(
              id: 'clip_v3',
              name: 'Pôr do Sol',
              type: TrackType.video,
              mediaId: 'stock_sunset',
              startTime: 8.5,
              duration: 3.5,
              sourceDuration: 4.0,
              demoColor: '#EA580C',
              filterPreset: FilterPreset.warm,
              transitionIn: TransitionType.zoomIn,
              transitionOut: TransitionType.fadeBlack,
              transitionDuration: 0.5,
            ),
          ],
        ),
        TimelineTrack(
          id: 'track_overlay_1',
          name: 'Sobreposição',
          type: TrackType.image,
          clips: [
            const TimelineClip(
              id: 'clip_img1',
              name: 'Selo REC',
              type: TrackType.image,
              startTime: 0.8,
              duration: 3.2,
              sourceDuration: 10.0,
              stickerIcon: 'bolt',
              demoColor: '#F59E0B',
              posX: 0.85,
              posY: 0.18,
              scale: 1.0,
            ),
          ],
        ),
        TimelineTrack(
          id: 'track_text_1',
          name: 'Texto',
          type: TrackType.text,
          clips: [
            const TimelineClip(
              id: 'clip_txt1',
              name: 'Título Principal',
              type: TrackType.text,
              startTime: 0.4,
              duration: 3.4,
              sourceDuration: 10.0,
              text: 'CUTFLOW STUDIO',
              fontSize: 42,
              textColor: '#FFFFFF',
              backgroundColor: '#0B0D12',
              posX: 0.5,
              posY: 0.5,
              textAnimation: TextAnimationType.pop,
            ),
            const TimelineClip(
              id: 'clip_txt2',
              name: 'Legenda',
              type: TrackType.text,
              startTime: 4.5,
              duration: 3.5,
              sourceDuration: 10.0,
              text: 'Edição rápida no Celular e Desktop',
              fontSize: 28,
              textColor: '#22D3EE',
              backgroundColor: '#131722',
              posX: 0.5,
              posY: 0.82,
              textAnimation: TextAnimationType.slideUp,
            ),
          ],
        ),
        TimelineTrack(
          id: 'track_audio_1',
          name: 'Áudio',
          type: TrackType.audio,
          clips: [
            const TimelineClip(
              id: 'clip_a1',
              name: 'Lo-Fi Beat Studio',
              type: TrackType.audio,
              mediaId: 'stock_beat',
              startTime: 0.0,
              duration: 12.0,
              sourceDuration: 12.0,
              volume: 0.85,
              demoColor: '#10B981',
            ),
          ],
        ),
      ],
    );
  }

  void loadProject(VideoProject project) {
    pause();
    _undoStack.clear();
    _redoStack.clear();
    _project = project;
    _selectedClipId = null;
    _playhead = 0.0;
    notifyListeners();
  }

  void _pushUndo() {
    _undoStack.add(_project);
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_project);
    _project = _undoStack.removeLast();
    if (_selectedClipId != null && selectedClip == null) {
      _selectedClipId = null;
    }
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_project);
    _project = _redoStack.removeLast();
    if (_selectedClipId != null && selectedClip == null) {
      _selectedClipId = null;
    }
    notifyListeners();
  }

  void setProjectName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == _project.name) return;
    _pushUndo();
    _project = _project.copyWith(name: trimmed);
    notifyListeners();
  }

  void setAspectRatio(AspectRatioPreset ratio) {
    if (ratio == _project.aspectRatio) return;
    _pushUndo();
    _project = _project.copyWith(aspectRatio: ratio);
    notifyListeners();
  }

  void setTimelineZoom(double pxPerSec) {
    _pixelsPerSecond = pxPerSec.clamp(24.0, 1400.0);
    notifyListeners();
  }

  void setTimeScale(TimeScaleUnit unit) {
    _timeScale = unit;
    _pixelsPerSecond = unit.defaultPps;
    notifyListeners();
  }

  void stepPlayhead(int direction) {
    final delta = _timeScale.stepSeconds * direction;
    seek(_playhead + delta);
  }

  bool copySelectedClip() {
    final clip = selectedClip;
    if (clip == null) return false;
    _clipboard = clip;
    notifyListeners();
    return true;
  }

  bool cutSelectedClip() {
    if (!copySelectedClip()) return false;
    deleteSelectedClip();
    return true;
  }

  bool pasteClipAtPlayhead({String? targetTrackId}) {
    final source = _clipboard;
    if (source == null) return false;

    int trackIdx = targetTrackId != null
        ? _project.tracks.indexWhere((t) => t.id == targetTrackId)
        : -1;
    if (trackIdx == -1 || _project.tracks[trackIdx].type != source.type) {
      trackIdx = _project.tracks.indexWhere((t) => t.type == source.type);
    }
    if (trackIdx == -1) return false;

    _pushUndo();
    final pasted = source.copyWith(
      id: generateId(),
      startTime: _playhead,
    );
    final track = _project.tracks[trackIdx];
    final updatedTracks = [..._project.tracks];
    updatedTracks[trackIdx] = track.copyWith(clips: [...track.clips, pasted]);
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = pasted.id;
    notifyListeners();
    return true;
  }

  void rippleDeleteSelectedClip() {
    final id = _selectedClipId;
    if (id == null) return;

    for (int t = 0; t < _project.tracks.length; t++) {
      final track = _project.tracks[t];
      final cIdx = track.clips.indexWhere((c) => c.id == id);
      if (cIdx == -1) continue;

      _pushUndo();
      final removed = track.clips[cIdx];
      final shift = removed.duration;
      final remaining = track.clips
          .where((c) => c.id != id)
          .map(
            (c) => c.startTime >= removed.startTime
                ? c.copyWith(startTime: (c.startTime - shift).clamp(0.0, 3600.0))
                : c,
          )
          .toList();

      final updatedTracks = [..._project.tracks];
      updatedTracks[t] = track.copyWith(clips: remaining);
      _project = _project.copyWith(tracks: updatedTracks);
      _selectedClipId = null;
      notifyListeners();
      return;
    }
  }

  void closeTrackGaps(String trackId) {
    final idx = _project.tracks.indexWhere((t) => t.id == trackId);
    if (idx == -1) return;
    final track = _project.tracks[idx];
    if (track.clips.isEmpty) return;

    _pushUndo();
    final sorted = [...track.clips]..sort((a, b) => a.startTime.compareTo(b.startTime));
    double cursor = 0.0;
    final packed = <TimelineClip>[];
    for (final c in sorted) {
      packed.add(c.copyWith(startTime: cursor));
      cursor += c.duration;
    }

    final updatedTracks = [..._project.tracks];
    updatedTracks[idx] = track.copyWith(clips: packed);
    _project = _project.copyWith(tracks: updatedTracks);
    notifyListeners();
  }

  bool freezeFrameAtPlayhead() {
    final clip = selectedClip;
    if (clip == null || clip.type != TrackType.video) return false;
    final idx = _project.tracks.indexWhere((t) => t.clips.any((c) => c.id == clip.id));
    if (idx == -1) return false;

    _pushUndo();
    final frozen = clip.copyWith(
      id: generateId(),
      name: '${clip.name} (Congelado)',
      startTime: _playhead,
      duration: 2.0,
      speed: 0.25,
      isMuted: true,
    );
    final track = _project.tracks[idx];
    final updatedTracks = [..._project.tracks];
    updatedTracks[idx] = track.copyWith(clips: [...track.clips, frozen]);
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = frozen.id;
    notifyListeners();
    return true;
  }

  void toggleReverseSelectedClip() {
    updateSelectedClip((c) => c.copyWith(isReversed: !c.isReversed));
  }

  void toggleMuteSelectedClip() {
    updateSelectedClip((c) => c.copyWith(isMuted: !c.isMuted));
  }

  bool moveClipToTrack(String clipId, String targetTrackId) {
    TimelineClip? moving;
    int sourceTrackIdx = -1;
    for (int i = 0; i < _project.tracks.length; i++) {
      final idx = _project.tracks[i].clips.indexWhere((c) => c.id == clipId);
      if (idx != -1) {
        moving = _project.tracks[i].clips[idx];
        sourceTrackIdx = i;
        break;
      }
    }
    final targetTrackIdx = _project.tracks.indexWhere((t) => t.id == targetTrackId);
    if (moving == null ||
        sourceTrackIdx == -1 ||
        targetTrackIdx == -1 ||
        sourceTrackIdx == targetTrackIdx) {
      return false;
    }
    if (_project.tracks[targetTrackIdx].type != moving.type) return false;

    _pushUndo();
    final updatedTracks = [..._project.tracks];
    updatedTracks[sourceTrackIdx] = updatedTracks[sourceTrackIdx].copyWith(
      clips: updatedTracks[sourceTrackIdx].clips.where((c) => c.id != clipId).toList(),
    );
    updatedTracks[targetTrackIdx] = updatedTracks[targetTrackIdx].copyWith(
      clips: [...updatedTracks[targetTrackIdx].clips, moving],
    );
    _project = _project.copyWith(tracks: updatedTracks);
    notifyListeners();
    return true;
  }

  void addMarkerAtPlayhead({String? label}) {
    _pushUndo();
    final idx = _project.markers.length + 1;
    final marker = TimelineMarker(
      id: generateId(),
      time: _playhead,
      label: label ?? 'M$idx',
    );
    _project = _project.copyWith(markers: [..._project.markers, marker]);
    notifyListeners();
  }

  void removeMarker(String markerId) {
    _pushUndo();
    _project = _project.copyWith(
      markers: _project.markers.where((m) => m.id != markerId).toList(),
    );
    notifyListeners();
  }

  void seek(double seconds) {
    final maxDur = _project.totalDuration;
    _playhead = seconds.clamp(0.0, maxDur);
    notifyListeners();
  }

  void togglePlayPause() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void play() {
    if (_isPlaying) return;
    if (_playhead >= _project.totalDuration - 0.05) {
      _playhead = 0.0;
    }
    _isPlaying = true;
    notifyListeners();

    const step = 1 / 30;
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      _playhead += step;
      if (_playhead >= _project.totalDuration) {
        _playhead = _project.totalDuration;
        pause();
        return;
      }
      notifyListeners();
    });
  }

  void pause() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    if (_isPlaying) {
      _isPlaying = false;
      notifyListeners();
    }
  }

  void selectClip(String? clipId) {
    if (_selectedClipId == clipId) return;
    _selectedClipId = clipId;
    notifyListeners();
  }

  void importLocalMedia({
    required String name,
    required String localPath,
    required TrackType type,
    double duration = 5.0,
    bool addToTimelineImmediately = true,
  }) {
    final asset = MediaAsset(
      id: generateId(),
      name: name,
      type: type,
      duration: duration,
      localPath: localPath,
      demoColor: type == TrackType.audio
          ? '#10B981'
          : type == TrackType.image
              ? '#8B5CF6'
              : '#3B82F6',
      subtitle: 'Arquivo local',
    );

    _pushUndo();
    _project = _project.copyWith(
      mediaBin: [asset, ..._project.mediaBin],
    );

    if (addToTimelineImmediately) {
      _insertMediaAssetWithoutUndo(asset);
    }
    notifyListeners();
  }

  void addMediaToTimeline(MediaAsset asset) {
    _pushUndo();
    _insertMediaAssetWithoutUndo(asset);
    notifyListeners();
  }

  void _insertMediaAssetWithoutUndo(MediaAsset asset) {
    final targetIndex = _project.tracks.indexWhere((t) => t.type == asset.type);
    if (targetIndex == -1) return;

    final track = _project.tracks[targetIndex];
    double startAt = 0.0;
    if (track.clips.isNotEmpty) {
      startAt = track.clips
          .map((c) => c.endTime)
          .reduce((a, b) => a > b ? a : b);
    }

    final clip = TimelineClip(
      id: generateId(),
      name: asset.name,
      type: asset.type,
      mediaId: asset.id,
      localPath: asset.localPath,
      startTime: startAt,
      duration: asset.duration,
      sourceDuration: asset.duration,
      demoColor: asset.demoColor,
      thumbnailUrl: asset.thumbnailUrl,
      waveform: asset.waveform.isNotEmpty
          ? asset.waveform
          : (asset.type == TrackType.audio
              ? generateDemoWaveform(asset.id.hashCode)
              : const []),
    );

    final updatedTrack = track.copyWith(clips: [...track.clips, clip]);
    final updatedTracks = [..._project.tracks];
    updatedTracks[targetIndex] = updatedTrack;
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = clip.id;
  }

  void addTextClip({
    String text = 'Novo Texto',
    double fontSize = 36.0,
    String textColor = '#FFFFFF',
    String backgroundColor = '#0B0D12',
    TextAnimationType animation = TextAnimationType.fade,
    double posY = 0.5,
  }) {
    final idx = _project.tracks.indexWhere((t) => t.type == TrackType.text);
    if (idx == -1) return;

    _pushUndo();
    final track = _project.tracks[idx];
    final clip = TimelineClip(
      id: generateId(),
      name: text.length > 18 ? '${text.substring(0, 18)}…' : text,
      type: TrackType.text,
      startTime: _playhead,
      duration: 3.0,
      sourceDuration: 15.0,
      text: text,
      fontSize: fontSize,
      textColor: textColor,
      backgroundColor: backgroundColor,
      textAnimation: animation,
      posX: 0.5,
      posY: posY,
    );

    final updatedTracks = [..._project.tracks];
    updatedTracks[idx] = track.copyWith(clips: [...track.clips, clip]);
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = clip.id;
    notifyListeners();
  }

  void addStickerClip({
    required String name,
    required String iconKey,
    required String colorHex,
  }) {
    final idx = _project.tracks.indexWhere((t) => t.type == TrackType.image);
    if (idx == -1) return;

    _pushUndo();
    final track = _project.tracks[idx];
    final clip = TimelineClip(
      id: generateId(),
      name: name,
      type: TrackType.image,
      startTime: _playhead,
      duration: 3.0,
      sourceDuration: 15.0,
      stickerIcon: iconKey,
      demoColor: colorHex,
      posX: 0.5,
      posY: 0.35,
      scale: 1.0,
    );

    final updatedTracks = [..._project.tracks];
    updatedTracks[idx] = track.copyWith(clips: [...track.clips, clip]);
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = clip.id;
    notifyListeners();
  }

  void updateSelectedClip(
    TimelineClip Function(TimelineClip clip) updater, {
    bool recordHistory = true,
  }) {
    final id = _selectedClipId;
    if (id == null) return;
    updateClipById(id, updater, recordHistory: recordHistory);
  }

  void updateClipById(
    String clipId,
    TimelineClip Function(TimelineClip clip) updater, {
    bool recordHistory = true,
  }) {
    bool found = false;
    final updatedTracks = _project.tracks.map((track) {
      final newClips = track.clips.map((clip) {
        if (clip.id == clipId) {
          found = true;
          return updater(clip);
        }
        return clip;
      }).toList();
      return track.copyWith(clips: newClips);
    }).toList();

    if (!found) return;
    if (recordHistory) _pushUndo();
    _project = _project.copyWith(tracks: updatedTracks);
    notifyListeners();
  }

  /// Splits the currently selected clip (or the video clip under the playhead) at `_playhead`.
  bool splitAtPlayhead() {
    String? targetClipId = _selectedClipId;
    if (targetClipId == null) {
      // Fall back to first clip under playhead
      for (final track in _project.tracks) {
        for (final clip in track.clips) {
          if (_playhead > clip.startTime + 0.15 &&
              _playhead < clip.endTime - 0.15) {
            targetClipId = clip.id;
            break;
          }
        }
        if (targetClipId != null) break;
      }
    }
    if (targetClipId == null) return false;

    for (int t = 0; t < _project.tracks.length; t++) {
      final track = _project.tracks[t];
      final cIdx = track.clips.indexWhere((c) => c.id == targetClipId);
      if (cIdx == -1) continue;

      final clip = track.clips[cIdx];
      if (_playhead <= clip.startTime + 0.15 ||
          _playhead >= clip.endTime - 0.15) {
        return false;
      }

      _pushUndo();
      final leftDur = _playhead - clip.startTime;
      final rightDur = clip.duration - leftDur;

      final leftClip = clip.copyWith(
        duration: leftDur,
        transitionOut: TransitionType.none,
      );
      final rightClip = clip.copyWith(
        id: generateId(),
        name: '${clip.name} (2)',
        startTime: _playhead,
        duration: rightDur,
        trimStart: clip.trimStart + (leftDur * clip.speed),
        transitionIn: TransitionType.none,
      );

      final newClips = [...track.clips];
      newClips.replaceRange(cIdx, cIdx + 1, [leftClip, rightClip]);

      final updatedTracks = [..._project.tracks];
      updatedTracks[t] = track.copyWith(clips: newClips);
      _project = _project.copyWith(tracks: updatedTracks);
      _selectedClipId = rightClip.id;
      notifyListeners();
      return true;
    }
    return false;
  }

  void toggleMagneticSnap() {
    _magneticSnap = !_magneticSnap;
    notifyListeners();
  }

  void addTrack(TrackType type) {
    _pushUndo();
    final count = _project.tracks.where((t) => t.type == type).length + 1;
    final track = TimelineTrack(
      id: generateId(),
      name: '${type.label} $count',
      type: type,
    );
    _project = _project.copyWith(tracks: [..._project.tracks, track]);
    notifyListeners();
  }

  void addUploadedMedia(UploadedMediaResult uploaded, {String serverBaseUrl = 'http://localhost:3030'}) {
    final TrackType type;
    if (uploaded.mimeType.startsWith('audio/')) {
      type = TrackType.audio;
    } else if (uploaded.mimeType.startsWith('image/')) {
      type = TrackType.image;
    } else {
      type = TrackType.video;
    }
    final cleanBase = serverBaseUrl.endsWith('/')
        ? serverBaseUrl.substring(0, serverBaseUrl.length - 1)
        : serverBaseUrl;
    final fullThumb = uploaded.thumbnailUrl != null ? '$cleanBase${uploaded.thumbnailUrl}' : null;

    final asset = MediaAsset(
      id: uploaded.mediaId,
      name: uploaded.originalName,
      type: type,
      duration: uploaded.duration,
      demoColor: type == TrackType.audio
          ? '#10B981'
          : type == TrackType.image
              ? '#8B5CF6'
              : '#2563EB',
      subtitle: 'Enviado • ${uploaded.duration.toStringAsFixed(1)}s',
      thumbnailUrl: fullThumb,
      waveform: uploaded.waveform,
    );

    _pushUndo();
    _project = _project.copyWith(mediaBin: [asset, ..._project.mediaBin]);
    _insertMediaAssetWithoutUndo(asset);
    notifyListeners();
  }

  void addKeyframeAtPlayhead() {
    final clip = selectedClip;
    if (clip == null) return;
    final localTime = (_playhead - clip.startTime).clamp(0.0, clip.duration);
    final sampled = clip.sampleTransformAt(localTime);
    final kf = ClipKeyframe(
      time: double.parse(localTime.toStringAsFixed(2)),
      posX: sampled.posX,
      posY: sampled.posY,
      scale: sampled.scale,
      rotation: sampled.rotation,
      opacity: sampled.opacity,
    );
    final filtered = clip.keyframes
        .where((k) => (k.time - kf.time).abs() > 0.12)
        .toList()
      ..add(kf)
      ..sort((a, b) => a.time.compareTo(b.time));
    updateSelectedClip((c) => c.copyWith(keyframes: filtered));
  }

  void removeKeyframeAt(int index) {
    final clip = selectedClip;
    if (clip == null || index < 0 || index >= clip.keyframes.length) return;
    final next = [...clip.keyframes]..removeAt(index);
    updateSelectedClip((c) => c.copyWith(keyframes: next));
  }

  void applyKeyframePreset(String preset) {
    final clip = selectedClip;
    if (clip == null) return;
    final dur = clip.duration;
    List<ClipKeyframe> kfs;
    if (preset == 'kenBurnsIn') {
      kfs = [
        ClipKeyframe(time: 0, posX: clip.posX, posY: clip.posY, scale: 1.0, rotation: clip.rotation.toDouble(), opacity: 1.0),
        ClipKeyframe(time: dur, posX: clip.posX, posY: clip.posY, scale: 1.28, rotation: clip.rotation.toDouble(), opacity: 1.0),
      ];
    } else if (preset == 'kenBurnsOut') {
      kfs = [
        ClipKeyframe(time: 0, posX: clip.posX, posY: clip.posY, scale: 1.28, rotation: clip.rotation.toDouble(), opacity: 1.0),
        ClipKeyframe(time: dur, posX: clip.posX, posY: clip.posY, scale: 1.0, rotation: clip.rotation.toDouble(), opacity: 1.0),
      ];
    } else {
      kfs = [
        ClipKeyframe(time: 0, posX: clip.posX, posY: clip.posY, scale: 0.9, rotation: clip.rotation.toDouble(), opacity: 0.0),
        ClipKeyframe(time: dur * 0.25, posX: clip.posX, posY: clip.posY, scale: 1.05, rotation: clip.rotation.toDouble(), opacity: 1.0),
        ClipKeyframe(time: dur, posX: clip.posX, posY: clip.posY, scale: 1.0, rotation: clip.rotation.toDouble(), opacity: 1.0),
      ];
    }
    updateSelectedClip((c) => c.copyWith(keyframes: kfs));
  }

  bool extractAudioFromSelectedVideo() {
    final clip = selectedClip;
    if (clip == null || clip.type != TrackType.video) return false;
    final audioIdx = _project.tracks.indexWhere((t) => t.type == TrackType.audio);
    if (audioIdx == -1) return false;

    _pushUndo();
    final extracted = TimelineClip(
      id: generateId(),
      name: '${clip.name} (Áudio)',
      type: TrackType.audio,
      mediaId: clip.mediaId,
      localPath: clip.localPath,
      startTime: clip.startTime,
      duration: clip.duration,
      sourceDuration: clip.sourceDuration,
      trimStart: clip.trimStart,
      speed: clip.speed,
      volume: clip.volume,
      audioFadeIn: clip.audioFadeIn,
      audioFadeOut: clip.audioFadeOut,
      noiseReduction: clip.noiseReduction,
      waveform: clip.waveform.isNotEmpty
          ? clip.waveform
          : generateDemoWaveform(clip.id.hashCode),
      demoColor: '#10B981',
    );

    final updatedTracks = _project.tracks.map((track) {
      if (track.type == TrackType.audio && track.id == _project.tracks[audioIdx].id) {
        return track.copyWith(clips: [...track.clips, extracted]);
      }
      return track.copyWith(
        clips: track.clips
            .map((c) => c.id == clip.id ? c.copyWith(isMuted: true) : c)
            .toList(),
      );
    }).toList();

    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = extracted.id;
    notifyListeners();
    return true;
  }

  int generateAutoCaptions(String script) {
    final idx = _project.tracks.indexWhere((t) => t.type == TrackType.text);
    if (idx == -1) return 0;

    final lines = script
        .split(RegExp(r'[\n.!?]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (lines.isEmpty) return 0;

    _pushUndo();
    final track = _project.tracks[idx];
    double cursor = _playhead;
    final generated = <TimelineClip>[];

    for (final line in lines) {
      final words = line.split(RegExp(r'\s+')).length;
      final dur = (words * 0.42).clamp(1.4, 4.2);
      generated.add(
        TimelineClip(
          id: generateId(),
          name: line.length > 18 ? '${line.substring(0, 18)}…' : line,
          type: TrackType.text,
          startTime: cursor,
          duration: dur,
          sourceDuration: 20.0,
          text: line,
          fontSize: 30,
          textColor: '#FACC15',
          backgroundColor: '#0B0D12',
          posX: 0.5,
          posY: 0.84,
          textAnimation: TextAnimationType.pop,
        ),
      );
      cursor += dur + 0.08;
    }

    final updatedTracks = [..._project.tracks];
    updatedTracks[idx] = track.copyWith(clips: [...track.clips, ...generated]);
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = generated.first.id;
    notifyListeners();
    return generated.length;
  }

  int applySilenceTrimSegments(List<SilenceSegment> segments) {
    final clip = selectedClip;
    if (clip == null || segments.isEmpty) return 0;

    for (int t = 0; t < _project.tracks.length; t++) {
      final track = _project.tracks[t];
      final cIdx = track.clips.indexWhere((c) => c.id == clip.id);
      if (cIdx == -1) continue;

      _pushUndo();
      double cursor = clip.startTime;
      final replacements = <TimelineClip>[];
      for (int i = 0; i < segments.length; i++) {
        final seg = segments[i];
        replacements.add(
          clip.copyWith(
            id: generateId(),
            name: '${clip.name} #${i + 1}',
            startTime: cursor,
            duration: seg.duration,
            trimStart: seg.trimStart,
          ),
        );
        cursor += seg.duration;
      }

      final newClips = [...track.clips]..replaceRange(cIdx, cIdx + 1, replacements);
      final updatedTracks = [..._project.tracks];
      updatedTracks[t] = track.copyWith(clips: newClips);
      _project = _project.copyWith(tracks: updatedTracks);
      _selectedClipId = replacements.first.id;
      notifyListeners();
      return replacements.length;
    }
    return 0;
  }

  static VideoProject createReelsTemplate() {
    final base = createDemoProject(aspectRatio: AspectRatioPreset.portrait9x16);
    return base.copyWith(name: 'Template Reels Viral 9:16');
  }

  static VideoProject createPromoTemplate() {
    final base = createDemoProject(aspectRatio: AspectRatioPreset.square1x1);
    return base.copyWith(name: 'Template Anúncio 1:1');
  }

  void moveClip(String clipId, double deltaSeconds, {bool recordHistory = false}) {
    final snapPoints = <double>[0.0, _playhead];
    if (_magneticSnap) {
      for (final track in _project.tracks) {
        for (final other in track.clips) {
          if (other.id == clipId) continue;
          snapPoints.add(other.startTime);
          snapPoints.add(other.endTime);
        }
      }
    }

    updateClipById(
      clipId,
      (clip) {
        var nextStart = (clip.startTime + deltaSeconds).clamp(0.0, 3600.0);
        if (_magneticSnap) {
          const threshold = 0.16;
          for (final sp in snapPoints) {
            if ((nextStart - sp).abs() < threshold) {
              nextStart = sp;
              break;
            }
            if (((nextStart + clip.duration) - sp).abs() < threshold) {
              nextStart = (sp - clip.duration).clamp(0.0, 3600.0);
              break;
            }
          }
        }
        return clip.copyWith(startTime: nextStart);
      },
      recordHistory: recordHistory,
    );
  }

  void trimClipStart(String clipId, double deltaSeconds, {bool recordHistory = false}) {
    updateClipById(
      clipId,
      (clip) {
        final maxDelta = clip.duration - 0.3;
        final clampedDelta = deltaSeconds.clamp(-clip.startTime, maxDelta);
        final newStart = clip.startTime + clampedDelta;
        final newDur = clip.duration - clampedDelta;
        final newTrim = (clip.trimStart + clampedDelta * clip.speed).clamp(0.0, clip.sourceDuration);
        return clip.copyWith(
          startTime: newStart,
          duration: newDur,
          trimStart: newTrim,
        );
      },
      recordHistory: recordHistory,
    );
  }

  void trimClipEnd(String clipId, double deltaSeconds, {bool recordHistory = false}) {
    updateClipById(
      clipId,
      (clip) {
        final newDur = (clip.duration + deltaSeconds).clamp(0.3, 600.0);
        return clip.copyWith(duration: newDur);
      },
      recordHistory: recordHistory,
    );
  }

  void duplicateSelectedClip() {
    final clip = selectedClip;
    if (clip == null) return;

    for (int t = 0; t < _project.tracks.length; t++) {
      final track = _project.tracks[t];
      if (!track.clips.any((c) => c.id == clip.id)) continue;

      _pushUndo();
      final copy = clip.copyWith(
        id: generateId(),
        name: '${clip.name} cópia',
        startTime: clip.endTime + 0.1,
      );
      final updatedTracks = [..._project.tracks];
      updatedTracks[t] = track.copyWith(clips: [...track.clips, copy]);
      _project = _project.copyWith(tracks: updatedTracks);
      _selectedClipId = copy.id;
      notifyListeners();
      return;
    }
  }

  void deleteSelectedClip() {
    final id = _selectedClipId;
    if (id == null) return;

    _pushUndo();
    final updatedTracks = _project.tracks
        .map((t) => t.copyWith(
              clips: t.clips.where((c) => c.id != id).toList(),
            ))
        .toList();
    _project = _project.copyWith(tracks: updatedTracks);
    _selectedClipId = null;
    notifyListeners();
  }

  void toggleTrackMute(String trackId) {
    _pushUndo();
    final updatedTracks = _project.tracks
        .map((t) => t.id == trackId ? t.copyWith(isMuted: !t.isMuted) : t)
        .toList();
    _project = _project.copyWith(tracks: updatedTracks);
    notifyListeners();
  }

  void toggleTrackVisibility(String trackId) {
    _pushUndo();
    final updatedTracks = _project.tracks
        .map((t) => t.id == trackId ? t.copyWith(isHidden: !t.isHidden) : t)
        .toList();
    _project = _project.copyWith(tracks: updatedTracks);
    notifyListeners();
  }

  List<TimelineClip> activeClipsOfType(TrackType type) {
    final result = <TimelineClip>[];
    for (final track in _project.tracks) {
      if (track.type != type || track.isHidden) continue;
      for (final clip in track.clips) {
        if (_playhead >= clip.startTime && _playhead <= clip.endTime) {
          result.add(clip);
        }
      }
    }
    return result;
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    super.dispose();
  }
}
