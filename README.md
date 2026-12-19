# Course Transcription Library

A repeatable, idempotent batch transcriber for a shelf of audio/video files on a
shared drive (NAS over SMB, or any local folder). It transcribes every file
locally with Whisper (`mlx_whisper`, Apple Silicon), writes a plain-text
transcript next to each source file, and keeps a structured manifest
(`index.json` / `index.md`) grouped and ordered by folder so an AI agent can read
the corpus folder by folder.

It is built to run unattended for a long time:

* **Idempotent.** A file that already has a non-empty `.txt` beside it is never
  transcribed again. The `.txt` on the share is the source of truth, so re-running
  is always safe.
* **Self-continuing.** Each file has a timeout; a hung or repeatedly failing file
  is skipped, never blocking the queue. In watch mode it rescans for newly added
  files forever.
* **NAS-resilient.** If the share drops mid-run it waits and silently remounts
  (using the keychain login) instead of crashing.
* **Multi-machine.** Point several Macs at the same share and they split the work
  without ever transcribing the same file twice (see below).

## Requirements

* macOS on Apple Silicon
* `python3` (the system one is fine)
* `mlx_whisper`, installed in a project virtualenv (recent macOS Pythons refuse
  `pip install --user`): `python3 -m venv .venv && .venv/bin/pip install mlx-whisper`
  (`run.sh` uses `.venv` automatically; `MLX_WHISPER_BIN` overrides the binary)
* `ffmpeg` / `ffprobe`: `brew install ffmpeg`

## Setup

```bash
cp config.example.json config.json
# edit config.json: set source_roots to your media folder(s), and the NAS
# fields if you transcribe off an SMB share.
```

`config.json` is git-ignored, so your NAS host/IP and mount paths stay local.

Key config fields:

| field | meaning |
|-------|---------|
| `source_roots` | folders to scan for media (recursively) |
| `model` | Whisper model id (default `whisper-large-v3-turbo`) |
| `extensions` | file extensions treated as media |
| `watch_seconds` | rescan interval; `0` means a single pass then exit |
| `per_file_timeout_sec` | kill a stuck transcription after this long |
| `max_attempts` | give up on a file after this many failures |
| `nas_smb_url` / `nas_mount_point` | used to auto-remount a dropped SMB share |
| `nas_candidate_roots` | mount points to try each pass (first live one wins) |

## Run

```bash
./run.sh                 # transcribe everything in config, watch for new files
./run.sh --once          # single pass, then exit
./run.sh "/extra/folder" # also include an extra folder this run
```

`run.sh` keeps the Mac awake (`caffeinate`) for the duration and releases on exit.

## Speed: transcribe several files at once

Set `"workers": 2` in `config.json` to transcribe two files at the same time on
one Mac (default `1`). Each file keeps its own claim marker, so workers never
collide. On an M4 Pro, two workers roughly doubled throughput; the gain depends
on your GPU, so measure before raising it further.

The manifest (`index.json` / `index.md`) is rebuilt in the background at most every
5 minutes. Rebuilding it checks every file on the share, which used to stall the
queue before each file on large libraries.

## Output

* `<name>.txt` next to each source file (raw Whisper text).
* `index.json` / `index.md`: the manifest (totals, per-folder file lists, status,
  word counts, ETA).
* `AGENT_GUIDE.md`: how an agent should consume `index.json`.

## Running on more than one machine

The whole point of the shared-drive design is that you can add compute by adding
machines. On each Mac:

```bash
git clone <this-repo>
cd transcription-flow
cp config.example.json config.json   # point it at the SAME share
pip3 install --user mlx-whisper && brew install ffmpeg
./run.sh
```

### How they avoid doing the same job twice

Coordination is lock-free and needs no server or database. It rides entirely on
the shared filesystem:

1. **Finished work** is visible to everyone: a completed `<name>.txt` on the share
   makes every other machine skip that file (`INGEST existing`).
2. **In-flight work** is claimed. Before transcribing a file, a machine atomically
   creates a `<name>.txt.claim` marker on the share using `O_EXCL` (create only if
   it does not exist). The filesystem guarantees exactly one machine wins that
   race, so two Macs never start the same file. The marker records
   `hostname|pid|timestamp`.
3. A machine that sees a **fresh** claim owned by someone else skips that file and
   moves on.
4. A **stale** claim (older than one per-file timeout, meaning the owner crashed or
   the share dropped) or a claim left by this same host (a dead prior run) is
   reclaimed automatically.
5. On success the worker writes the `.txt` and deletes its claim; on failure or
   timeout it deletes the claim so another machine can retry.

Net effect: `N` machines transcribe `N` different files at once, a dead worker's
file is picked up by another, and no file is ever processed twice.

Each machine keeps its own local `state.json`, `.lock`, and manifest; the only
shared state is the transcripts and claim markers on the drive.
