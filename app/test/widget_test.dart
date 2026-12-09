import 'package:cutflow/main.dart';
import 'package:cutflow/models/editor_models.dart';
import 'package:cutflow/state/editor_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EditorController logic', () {
    test('splitAtPlayhead splits a clip into two valid clips and supports undo/redo', () {
      final ctrl = EditorController(initialProject: EditorController.createDemoProject());
      final videoTrackBefore = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video);
      final initialCount = videoTrackBefore.clips.length;
      final firstClip = videoTrackBefore.clips.first;

      ctrl.selectClip(firstClip.id);
      ctrl.seek(firstClip.startTime + 1.5);

      final splitOk = ctrl.splitAtPlayhead();
      expect(splitOk, isTrue);

      final videoTrackAfter = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video);
      expect(videoTrackAfter.clips.length, initialCount + 1);
      expect(videoTrackAfter.clips[0].duration, closeTo(1.5, 0.01));
      expect(videoTrackAfter.clips[1].startTime, closeTo(firstClip.startTime + 1.5, 0.01));

      expect(ctrl.canUndo, isTrue);
      ctrl.undo();
      final videoTrackUndone = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video);
      expect(videoTrackUndone.clips.length, initialCount);

      expect(ctrl.canRedo, isTrue);
      ctrl.redo();
      final videoTrackRedone = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video);
      expect(videoTrackRedone.clips.length, initialCount + 1);

      ctrl.dispose();
    });

    test('VideoProject JSON round-trip preserves tracks, clips, and aspect ratio', () {
      final original = EditorController.createDemoProject(
        aspectRatio: AspectRatioPreset.portrait9x16,
      );
      final json = original.toJson();
      final restored = VideoProject.fromJson(json);

      expect(restored.name, original.name);
      expect(restored.aspectRatio, AspectRatioPreset.portrait9x16);
      expect(restored.tracks.length, original.tracks.length);
      expect(
        restored.tracks.first.clips.length,
        original.tracks.first.clips.length,
      );
    });

    test('Pro features: keyframes interpolation, extract audio, auto captions, and addTrack', () {
      final ctrl = EditorController(initialProject: EditorController.createDemoProject());
      final videoClip = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video).clips.first;

      ctrl.selectClip(videoClip.id);
      ctrl.applyKeyframePreset('kenBurnsIn');
      final updated = ctrl.selectedClip!;
      expect(updated.keyframes.length, 2);
      final midSample = updated.sampleTransformAt(updated.duration / 2);
      expect(midSample.scale, closeTo(1.14, 0.02));

      final tracksBefore = ctrl.project.tracks.length;
      ctrl.addTrack(TrackType.video);
      expect(ctrl.project.tracks.length, tracksBefore + 1);

      final extracted = ctrl.extractAudioFromSelectedVideo();
      expect(extracted, isTrue);

      final captionCount = ctrl.generateAutoCaptions('Olá mundo! Bem-vindo ao CutFlow Pro.');
      expect(captionCount, 2);

      // NLE Clipboard, Ripple Delete, Markers, Milliseconds Precision
      ctrl.setTimeScale(TimeScaleUnit.milliseconds);
      ctrl.seek(1.0);
      ctrl.stepPlayhead(1);
      expect(ctrl.playhead, closeTo(1.001, 0.0001));
      expect(formatTimecode(1.256, scale: TimeScaleUnit.milliseconds), '00:01.256');

      final clipToCopy = ctrl.project.tracks.firstWhere((t) => t.type == TrackType.video).clips.first;
      ctrl.selectClip(clipToCopy.id);
      expect(ctrl.copySelectedClip(), isTrue);
      expect(ctrl.pasteClipAtPlayhead(), isTrue);
      ctrl.addMarkerAtPlayhead(label: 'Cena');
      expect(ctrl.project.markers.length, 1);

      ctrl.dispose();
    });
  });

  group('Responsive UI', () {
    testWidgets('Opens Demo Project in Desktop layout (1280x800)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const CutFlowApp());
      expect(find.text('CutFlow Studio'), findsOneWidget);

      await tester.tap(find.text('Abrir Projeto Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Exportar'), findsOneWidget);
      expect(find.text('Inspetor'), findsOneWidget);
      expect(find.text('Cortar (S)'), findsOneWidget);
    });

    testWidgets('Opens Demo Project in Mobile layout (390x844)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const CutFlowApp());
      await tester.tap(find.text('Abrir Projeto Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Exportar'), findsOneWidget);
      expect(find.text('Mídia'), findsOneWidget);
      expect(find.text('Texto'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
    });
  });
}
