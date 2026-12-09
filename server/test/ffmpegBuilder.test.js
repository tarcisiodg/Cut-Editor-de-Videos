const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const {
  resolveDimensions,
  buildAtempoChain,
  buildFfmpegArgs,
} = require('../src/services/ffmpegBuilder');

test('resolveDimensions computes even dimensions for 16:9, 9:16, 1:1', () => {
  assert.deepEqual(resolveDimensions('16:9', '1080p'), { width: 1920, height: 1080 });
  assert.deepEqual(resolveDimensions('9:16', '1080p'), { width: 1080, height: 1920 });
  assert.deepEqual(resolveDimensions('1:1', '720p'), { width: 720, height: 720 });
});

test('buildAtempoChain splits extreme speeds into valid FFmpeg ranges', () => {
  assert.deepEqual(buildAtempoChain(1.0), []);
  assert.deepEqual(buildAtempoChain(4.0), ['atempo=2.0', 'atempo=2.0000']);
  assert.deepEqual(buildAtempoChain(0.25), ['atempo=0.5', 'atempo=0.5000']);
});

test('FFmpeg renders a real MP4 from a multi-track CutFlow project JSON', () => {
  const outPath = path.join(os.tmpdir(), `cutflow_test_${Date.now()}.mp4`);
  const project = {
    name: 'Test Render',
    aspectRatio: '16:9',
    tracks: [
      {
        id: 't1',
        type: 'video',
        name: 'Vídeo 1',
        isHidden: false,
        isMuted: false,
        clips: [
          {
            id: 'c1',
            name: 'Cena 1',
            type: 'video',
            startTime: 0,
            duration: 1.5,
            trimStart: 0,
            speed: 1.0,
            rotation: 0,
            demoColor: '#2563EB',
            filterPreset: 'cinematic',
            transitionIn: 'fade',
            transitionOut: 'fade',
            transitionDuration: 0.3,
          },
        ],
      },
      {
        id: 't2',
        type: 'text',
        name: 'Textos',
        isHidden: false,
        isMuted: false,
        clips: [
          {
            id: 'txt1',
            name: 'Título',
            type: 'text',
            text: 'CutFlow Studio',
            startTime: 0.2,
            duration: 1.0,
            fontSize: 42,
            textColor: '#FFFFFF',
            backgroundColor: '#000000',
            posX: 0.5,
            posY: 0.5,
          },
        ],
      },
    ],
  };

  const plan = buildFfmpegArgs({
    project,
    exportSettings: { format: 'mp4', resolution: '720p', fps: 24, quality: 'low' },
    assetMap: {},
    outputPath: outPath,
  });

  const result = spawnSync(plan.binary, plan.args, { encoding: 'utf8' });
  assert.equal(result.status, 0, `FFmpeg failed: ${result.stderr}`);
  assert.ok(fs.existsSync(outPath), 'Output MP4 should exist');
  const stats = fs.statSync(outPath);
  assert.ok(stats.size > 1000, 'Output MP4 should be non-empty');

  fs.unlinkSync(outPath);
});

test('HTTP API health and end-to-end render + download flow', async () => {
  const { app } = require('../src/index');
  const server = app.listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  const { port } = server.address();
  const base = `http://127.0.0.1:${port}`;

  try {
    const healthRes = await fetch(`${base}/api/health`);
    assert.equal(healthRes.status, 200);
    const health = await healthRes.json();
    assert.equal(health.status, 'ok');
    assert.equal(health.ffmpegAvailable, true);

    const startRes = await fetch(`${base}/api/render`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        project: {
          name: 'API E2E',
          aspectRatio: '9:16',
          tracks: [
            {
              id: 'v1',
              type: 'video',
              name: 'Vídeo 1',
              isHidden: false,
              isMuted: false,
              clips: [
                {
                  id: 'c1',
                  name: 'Cena',
                  type: 'video',
                  startTime: 0,
                  duration: 1.0,
                  demoColor: '#7C3AED',
                },
              ],
            },
          ],
        },
        exportSettings: { format: 'mp4', resolution: '720p', fps: 24, quality: 'low' },
      }),
    });
    assert.equal(startRes.status, 202);
    let job = await startRes.json();
    assert.ok(job.jobId);

    for (let i = 0; i < 40; i++) {
      if (job.status === 'completed' || job.status === 'failed') break;
      await new Promise((r) => setTimeout(r, 250));
      const pollRes = await fetch(`${base}/api/render/${job.jobId}`);
      assert.equal(pollRes.status, 200);
      job = await pollRes.json();
    }

    assert.equal(job.status, 'completed', `Job failed: ${job.error}`);
    assert.equal(job.progress, 100);

    const dlRes = await fetch(`${base}${job.downloadUrl}`);
    assert.equal(dlRes.status, 200);
    const buf = Buffer.from(await dlRes.arrayBuffer());
    assert.ok(buf.length > 1000, 'Downloaded MP4 should be non-empty');
  } finally {
    server.close();
  }
});
