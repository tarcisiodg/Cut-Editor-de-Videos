const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
const { RenderJobQueue } = require('./services/jobQueue');
const { createRenderRouter } = require('./routes/render');

const PORT = Number(process.env.PORT || 3030);
const WEB_PORT = Number(process.env.WEB_PORT || 8088);
const STORAGE_ROOT = path.join(__dirname, '..', 'storage');
const UPLOADS_DIR = path.join(STORAGE_ROOT, 'uploads');
const THUMBS_DIR = path.join(STORAGE_ROOT, 'thumbs');
const PROJECTS_DIR = path.join(STORAGE_ROOT, 'projects');
const EXPORTS_DIR = path.join(STORAGE_ROOT, 'exports');
const WEB_BUILD_DIR = path.join(__dirname, '..', '..', 'app', 'build', 'web');

const app = express();
app.use(cors());
app.use(express.json({ limit: '25mb' }));

const jobQueue = new RenderJobQueue(EXPORTS_DIR);
app.use(
  '/api',
  createRenderRouter({
    uploadsDir: UPLOADS_DIR,
    thumbsDir: THUMBS_DIR,
    projectsDir: PROJECTS_DIR,
    jobQueue,
  })
);

// Serve Flutter Web release build directly when available
if (fs.existsSync(WEB_BUILD_DIR)) {
  app.use(express.static(WEB_BUILD_DIR));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api')) return next();
    res.sendFile(path.join(WEB_BUILD_DIR, 'index.html'));
  });
} else {
  app.get('/', (_req, res) => {
    res.json({
      name: 'CutFlow Pro Render Server',
      hint: 'Execute "flutter build web" na pasta app/ para servir a interface web automaticamente.',
      endpoints: [
        'GET /api/health',
        'POST /api/media/upload',
        'GET /api/media/:mediaId/thumb',
        'POST /api/media/:mediaId/detect-silences',
        'GET /api/projects',
        'POST /api/projects',
        'DELETE /api/projects/:id',
        'POST /api/render',
        'GET /api/render/:jobId',
        'GET /api/render/:jobId/download',
      ],
    });
  });
}

if (require.main === module) {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`[CutFlow Pro Server] rodando em http://localhost:${PORT}`);
  });
  if (WEB_PORT && WEB_PORT !== PORT && fs.existsSync(WEB_BUILD_DIR)) {
    app.listen(WEB_PORT, '0.0.0.0', () => {
      console.log(`[CutFlow Web App] rodando em http://127.0.0.1:${WEB_PORT}`);
    });
  }
}

module.exports = { app };
