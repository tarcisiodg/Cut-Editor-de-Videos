const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { v4: uuidv4 } = require('uuid');
const { getFfmpegBinary } = require('../services/ffmpegBuilder');
const {
  probeMedia,
  generateThumbnail,
  extractWaveform,
  detectNonSilentSegments,
} = require('../services/mediaAnalyzer');

function createRenderRouter({ uploadsDir, thumbsDir, projectsDir, jobQueue }) {
  const router = express.Router();
  fs.mkdirSync(uploadsDir, { recursive: true });
  fs.mkdirSync(thumbsDir, { recursive: true });
  fs.mkdirSync(projectsDir, { recursive: true });

  // Maps mediaId -> { filePath, thumbPath }
  const assetMap = {};
  const thumbMap = {};

  const storage = multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, uploadsDir),
    filename: (_req, file, cb) => {
      const ext = path.extname(file.originalname || '') || '.bin';
      cb(null, `${uuidv4()}${ext}`);
    },
  });

  const upload = multer({
    storage,
    limits: { fileSize: 500 * 1024 * 1024 }, // 500 MB per media file
  });

  router.get('/health', (_req, res) => {
    const bin = getFfmpegBinary();
    res.json({
      status: 'ok',
      service: 'cutflow-render-server',
      ffmpegBinary: bin,
      ffmpegAvailable: Boolean(bin),
      features: [
        'ffmpeg-render',
        'waveform',
        'thumbnails',
        'silence-detect',
        'chroma-key',
        'audio-studio',
        'projects-storage',
      ],
    });
  });

  router.post('/media/upload', upload.single('file'), (req, res) => {
    if (!req.file) {
      return res.status(400).json({ error: 'Nenhum arquivo enviado no campo "file".' });
    }
    const mediaId = req.body.mediaId || uuidv4();
    assetMap[mediaId] = req.file.path;

    const info = probeMedia(req.file.path);
    const thumbPath = path.join(thumbsDir, `${mediaId}.jpg`);
    let thumbnailUrl = null;
    if (info.hasVideo && generateThumbnail(req.file.path, thumbPath)) {
      thumbMap[mediaId] = thumbPath;
      thumbnailUrl = `/api/media/${mediaId}/thumb`;
    }

    const waveform = info.hasAudio ? extractWaveform(req.file.path, 48) : [];

    res.json({
      mediaId,
      originalName: req.file.originalname,
      size: req.file.size,
      mimeType: req.file.mimetype,
      duration: info.duration,
      hasVideo: info.hasVideo,
      hasAudio: info.hasAudio,
      thumbnailUrl,
      waveform,
    });
  });

  router.get('/media/:mediaId/thumb', (req, res) => {
    const thumbPath = thumbMap[req.params.mediaId];
    if (!thumbPath || !fs.existsSync(thumbPath)) {
      return res.status(404).json({ error: 'Thumbnail não encontrada.' });
    }
    res.sendFile(thumbPath);
  });

  router.post('/media/:mediaId/detect-silences', (req, res) => {
    const filePath = assetMap[req.params.mediaId];
    if (!filePath || !fs.existsSync(filePath)) {
      return res.status(404).json({ error: 'Mídia não encontrada no servidor.' });
    }
    const { noiseDb = -30, minSilenceDur = 0.4 } = req.body || {};
    const result = detectNonSilentSegments(filePath, { noiseDb, minSilenceDur });
    res.json(result);
  });

  // Persistent Projects CRUD
  router.get('/projects', (_req, res) => {
    try {
      const files = fs.readdirSync(projectsDir).filter((f) => f.endsWith('.json'));
      const projects = files
        .map((f) => {
          try {
            return JSON.parse(fs.readFileSync(path.join(projectsDir, f), 'utf8'));
          } catch (_) {
            return null;
          }
        })
        .filter(Boolean)
        .sort((a, b) => (b.updatedAt || '').localeCompare(a.updatedAt || ''));
      res.json({ projects });
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  });

  router.post('/projects', (req, res) => {
    const project = req.body;
    if (!project || !project.id) {
      return res.status(400).json({ error: 'Projeto inválido: campo "id" obrigatório.' });
    }
    const safeId = String(project.id).replace(/[^a-zA-Z0-9_-]/g, '');
    const record = { ...project, id: safeId, updatedAt: new Date().toISOString() };
    fs.writeFileSync(
      path.join(projectsDir, `${safeId}.json`),
      JSON.stringify(record, null, 2),
      'utf8'
    );
    res.json(record);
  });

  router.delete('/projects/:id', (req, res) => {
    const safeId = String(req.params.id).replace(/[^a-zA-Z0-9_-]/g, '');
    const target = path.join(projectsDir, `${safeId}.json`);
    if (fs.existsSync(target)) {
      fs.unlinkSync(target);
    }
    res.json({ deleted: true, id: safeId });
  });

  router.post('/render', (req, res) => {
    const { project, exportSettings } = req.body || {};
    if (!project || !Array.isArray(project.tracks)) {
      return res.status(400).json({ error: 'Payload inválido: "project.tracks" é obrigatório.' });
    }

    const job = jobQueue.createJob({
      project,
      exportSettings: exportSettings || {},
      assetMap,
    });

    res.status(202).json(job);
  });

  router.get('/render/:jobId', (req, res) => {
    const job = jobQueue.getPublicJob(req.params.jobId);
    if (!job) {
      return res.status(404).json({ error: 'Job de renderização não encontrado.' });
    }
    res.json(job);
  });

  router.get('/render/:jobId/download', (req, res) => {
    const job = jobQueue.getJobRecord(req.params.jobId);
    if (!job) {
      return res.status(404).json({ error: 'Job de renderização não encontrado.' });
    }
    if (job.status !== 'completed' || !fs.existsSync(job.outputPath)) {
      return res.status(409).json({ error: 'Arquivo ainda não está pronto para download.' });
    }
    res.download(job.outputPath, job.filename);
  });

  return router;
}

module.exports = { createRenderRouter };
