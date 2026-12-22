# PolyStrata CLI Launcher + Voice Chat

Windows PowerShell launcher and chat box for [PolyStrata](https://github.com/simplexai-labs/PolyStrata), tested with Gemma 4 26B-A4B (Regular + Uncensored, 32K/64K) on an RTX 3070 8GB.

## Features
- WPF launcher: preset buttons with green serving dots, GPU/CPU/RAM line, live log, Stop, Live Monitor, Classic Console
- Non-blocking model load (window stays responsive), server error log shown in UI
- PowerShell chat box: slash-command menu, context bar, modes, history
- **Voice (F2 on/off)**: background Silero-VAD + Whisper listener, chat box stays live for typing/pasting while talking, continuous auto-send on pause, your words and the answer both printed, Kokoro natural voice speaks the answer, Esc stops speech and exits voice
- Voice settings: male/female, volume, mute, test voice
- Kokoro GGUF backend by default (llama-voice Vulkan, male am_adam / female af_heart, ~0.6s/sample, no Python); `/voice-onnx` switches to the ONNX fallback, `/voice-gguf` switches back

## Tested results (RTX 3070 8GB, 32GB RAM)
Gemma 4 26B-A4B UD-Q4_K_M, tuning `--vram-physical --vram-reserve-mib 256 --vram-pool --window 8 --mtp-window 8`:
- Regular: 93.6 tok/s (32K), 90.7 tok/s (64K)
- Uncensored (HauhauCS Balanced Q4_K_M): 94.3 tok/s (32K), 94.0 tok/s (64K)

## Requirements
- PolyStrata installed with presets in `terminal/strata-gemma4*.json`
- Python 3.12 venv in PolyStrata `terminal/.venv`
- Whisper.cpp (`whisper-cli.exe`, `ggml-small.en.bin`) + Silero VAD model `ggml-silero-v6.2.0.bin`
- Kokoro GGUF in `C:/Program Files/KokoroGGUF` (`llama-voice-cli.exe` + `kokoro-82m-q8_0.gguf`) for spoken answers; ONNX Kokoro (`kokoro-v1.0.onnx`, `voices-v1.0.bin`, `kokoro-speak.py`) as fallback

Paths at the top of each script point at the author's install; edit them for your machine.

## License
Copyright © 2026 Arin Menasakanian. All rights reserved. No part of this repository may be used, copied, modified, distributed, sublicensed, sold, or reused without prior written permission.
