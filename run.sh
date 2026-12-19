#!/bin/bash
# Repeatable course-transcription flow.
# Re-run anytime - files already transcribed are skipped automatically.
# Keeps the Mac awake for the duration (caffeinate), then releases on exit.
#
# Usage:
#   ./run.sh                      # transcribe all source_roots in config.json
#   ./run.sh "/extra/folder"      # also include extra folder(s) this run
cd "$(dirname "$0")" || exit 1
# Include Homebrew (ffmpeg/ffprobe) and the mlx_whisper bin dir explicitly so
# this works under launchd too, where the default PATH is minimal.
export PATH="$HOME/Library/Python/3.9/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
# Prefer the project virtualenv (.venv) when it exists, else system python3.
PY=python3
[ -x .venv/bin/python ] && PY=.venv/bin/python
exec caffeinate -i -s "$PY" transcribe_library.py "$@"
