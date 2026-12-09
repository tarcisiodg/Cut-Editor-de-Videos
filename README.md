# CutFlow Studio — Editor de Vídeos Multiplataforma

Editor de vídeos inspirado no CapCut e Clipchamp, desenvolvido com **Flutter** (Android, iOS, Windows e Web) e **backend híbrido em Node.js + FFmpeg nativo** para renderização em MP4 e WebM.

## Estrutura

- `app/` — Aplicativo Flutter responsivo:
  - **Desktop (`>= 900px`)**: Layout de 3 painéis (Biblioteca de Mídia, Preview, Inspetor) + Timeline Multipista inferior + atalhos de teclado (`Espaço`, `S`, `Delete`, `Ctrl+Z`, `Ctrl+Y`).
  - **Celular (`< 900px`)**: Preview no topo, Timeline multipista tocável no centro e dock inferior com *bottom sheets* para Mídia, Texto, Stickers, Edição, Filtros e Transições.
- `server/` — Servidor REST em Node.js + Express + `ffmpeg-static`:
  - Compila o JSON da timeline (cortes, trim, velocidade, filtros de cor, rotação, transições, legendas e mixagem de áudio) em um `filter_complex` nativo do FFmpeg.

## Como executar

### 1. Iniciar o servidor CutFlow Pro (FFmpeg + Interface Web)

```bash
cd server
npm install
npm start
```

O servidor inicia em `http://localhost:3030` (e também serve a interface web compilada em `http://127.0.0.1:8088` automaticamente quando `app/build/web` existir).
> Para exportar a partir de um celular na mesma rede Wi-Fi, abra `http://<IP-DO-SEU-PC>:3030` no navegador do celular ou informe esse endereço no modal **Exportar**.

### 2. Executar o app Flutter

```bash
cd app
flutter pub get
```

- **Windows Desktop**: `flutter run -d windows`
- **Android / iOS**: `flutter run` (com emulador ou aparelho conectado)
- **Web**: `flutter run -d chrome`

## Testes

```bash
# Backend + teste real de renderização MP4 com FFmpeg
cd server && npm test

# Frontend Flutter (análise estática + testes de unidade e layout Desktop/Mobile)
cd app && flutter analyze && flutter test
```
