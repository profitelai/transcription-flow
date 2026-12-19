# Agent Guide - Course Transcription Library

This folder is a machine-readable transcription corpus. Use `index.json` as the
single entry point.

## How to consume it
1. Read `index.json`.
2. `courses` is a list of folders, each a coherent course/section. They are
   sorted by `relative_path`. Within each course, `files` is sorted into lesson
   order (`order` = 1,2,3...).
3. For each course, iterate its `files` one by one. For each file:
   - `status` is "done", "failed", or "pending".
   - `transcript` is the absolute path to the plain-text transcript. Read it.
   - `title`, `words`, `duration_sec`, and `source` (original video) are metadata.
4. Analyze folder by folder: finish all files in one course before moving on,
   so your analysis stays grouped by course the way the material is organized.

## Fields in index.json
- `totals`: folders, files, transcribed, pending, eta_sec.
- `progress`: current_file, current_started_epoch (while a run is active).
- `courses[]`: group, folder_name, relative_path, folder_path, file_count,
  transcribed, files[].
- `courses[].files[]`: order, title, status, words, duration_sec, source,
  transcript.

## Notes
- Transcripts are raw Whisper output (no speaker labels, light punctuation).
- The library refreshes itself (watch mode) and re-running is always safe;
  files already done are never re-transcribed.
