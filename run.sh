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
exec caffeinate -i -s python3 transcribe_library.py "$@"
