const { spawn } = require('child_process');
const path = require('path');
const fs = require('fs');
const { v4: uuidv4 } = require('uuid');
const { buildFfmpegArgs } = require('./ffmpegBuilder');

class RenderJobQueue {
  constructor(exportsDir) {
    this.exportsDir = exportsDir;
    this.jobs = new Map();
    fs.mkdirSync(this.exportsDir, { recursive: true });
  }

  createJob({ project, exportSettings, assetMap }) {
    const jobId = uuidv4();
    const format = (exportSettings?.format || 'mp4').toLowerCase() === 'webm' ? 'webm' : 'mp4';
    const safeName = String(project?.name || 'cutflow_video')
      .replace(/[^a-zA-Z0-9_-]/g, '_')
      .slice(0, 40);
    const filename = `${safeName}_${jobId.slice(0, 8)}.${format}`;
    const outputPath = path.join(this.exportsDir, filename);

    const job = {
      jobId,
      status: 'queued',
      progress: 0,
      format,
      filename,
      outputPath,
      error: null,
      createdAt: new Date().toISOString(),
      completedAt: null,
    };

    this.jobs.set(jobId, job);
    this._startJob(job, { project, exportSettings, assetMap });
    return this.getPublicJob(jobId);
  }

  getPublicJob(jobId) {
    const job = this.jobs.get(jobId);
    if (!job) return null;
    return {
      jobId: job.jobId,
      status: job.status,
      progress: job.progress,
      format: job.format,
      filename: job.filename,
      error: job.error,
      createdAt: job.createdAt,
      completedAt: job.completedAt,
      downloadUrl: job.status === 'completed' ? `/api/render/${job.jobId}/download` : null,
    };
  }

  getJobRecord(jobId) {
    return this.jobs.get(jobId) || null;
  }

  _startJob(job, { project, exportSettings, assetMap }) {
    job.status = 'rendering';
    job.progress = 2;

    let plan;
    try {
      plan = buildFfmpegArgs({
        project,
        exportSettings,
        assetMap,
        outputPath: job.outputPath,
      });
    } catch (err) {
      job.status = 'failed';
      job.error = `Erro ao montar pipeline FFmpeg: ${err.message}`;
      return;
    }

    const stderrChunks = [];
    const child = spawn(plan.binary, plan.args, { windowsHide: true });

    child.stderr.on('data', (chunk) => {
      const text = chunk.toString();
      stderrChunks.push(text);
      const match = text.match(/time=(\d+):(\d+):(\d+(?:\.\d+)?)/);
      if (match && plan.totalDuration > 0) {
        const seconds =
          parseInt(match[1], 10) * 3600 +
          parseInt(match[2], 10) * 60 +
          parseFloat(match[3]);
        const pct = Math.min(99, Math.max(2, Math.round((seconds / plan.totalDuration) * 100)));
        job.progress = pct;
      }
    });

    child.on('error', (err) => {
      job.status = 'failed';
      job.error = `Falha ao executar FFmpeg: ${err.message}`;
    });

    child.on('close', (code) => {
      if (code === 0 && fs.existsSync(job.outputPath)) {
        job.status = 'completed';
        job.progress = 100;
        job.completedAt = new Date().toISOString();
      } else {
        job.status = 'failed';
        const tail = stderrChunks.join('').slice(-600);
        job.error = `FFmpeg encerrou com código ${code}. ${tail}`;
      }
    });
  }
}

module.exports = { RenderJobQueue };
