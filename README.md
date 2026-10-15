# custom mpv-webm
my improved version of https://github.com/ekisu/mpv-webm

> [!WARNING]
> this fork was made with AI and is slop. use at your own risk.

| [Download Script](https://github.com/dsetareh/mpv-webm/releases/download/latest/webm.lua) | [Download Config](https://github.com/dsetareh/mpv-webm/releases/download/latest/webm.conf)|
| ----------- | ----------- |

- renames `avc` and `avc-nvenc` preset back to `mp4` and `mp4-nvenc`
- allows for custom presets (such as x264 veryfast or nvenc P7)
- various `mp4-nvenc` fixes
    - actually works now
    - crf works too
- adds `mp4-compat` preset for compatibility with older devices
- osd revamp
    - shows output video length
    - shows source video height and fps
    - shows output video height and fps
    - less useless text (you'll need to memorize the keybinds)
    - cleaned up options page
- more output fps and resolution options (900p, 144fps, 5fps, etc...)
- speed controls (honors the player's playback speed and the `video_speed` option for every output format)
- adds animated `webp` output (libwebp; quality option, fps capped at 15 by default for smaller files)
- other minor changes

<img src="/img/main_osd.png" alt="Main UI Example" width="600px"/>

## usage

open the encoder with `Shift+W` (configurable via `keybind`):

| key | action |
| --- | --- |
| `1` / `2` | set start / end time at the current position |
| `!` / `@` | jump to the set start / end time |
| `c` | crop mode: `1`/`2` set corners, `r` resets |
| `o` | options page (arrows to navigate, `ENTER` to change) |
| `p` | preview the selection |
| `e` | encode |
| `ESC` | close |

## output formats

`mp4` (x264), `mp4-nvenc`, `mp4-compat` (x264 baseline profile/level 4.1 for old devices), `webm-vp8`, `webm-vp9`, `av1` (nvenc AV1), `hevc`, `gif`, `webp` (animated), `mp3`, `raw`.

per-format options (all in the options page, defaults in `webm.conf`):

- **mp4 / mp4-compat** — x264 preset via `mp4_preset` (0=veryfast .. 6=veryslow)
- **mp4-nvenc** — `nvenc_preset` (1..7), uses CQ instead of CRF
- **av1** — `av1_preset`, `av1_bframes`, `av1_lookahead`, `av1_gop_size`
- **gif** — quality presets via `gif_quality_preset` (`high` 256 colors / `balanced` 128 / `small` 64), overrides with `gif_max_colors`, `gif_fps`, `gif_dither_mode` + `gif_dither`; post-optimization with gifsicle via `gif_gifsicle_lossy` (0=off)
- **webp** — `webp_quality` (0-100), `webp_fps` cap (-1 = source fps; every frame is a full image so lower = much smaller), `webp_lossless`, `webp_effort` (0-6). sources reporting no fps (some VFR recordings) fall back to the measured fps
- **everything** — `crf` (hidden for gif/webp), `fps`, `scale_height`, `target_filesize` + `strict_filesize_constraint`, `twopass` (skipped automatically where it can't work: constant-quality x264/x265), `apply_current_filters`, `output_directory`, `output_template`

## speed controls

encodes honor both the player's current playback speed and the `video_speed` option (0.5x-10x, options page) — a 4s selection at 2x produces a 2s clip. start/end times stay correct at any speed (the encoder timeline is computed from the source selection), audio is retimed to match, and subtitles are adjusted. applies to every format with video or audio output.

## upstream fixes included

this branch also pulls in fixes from upstream ekisu/mpv-webm: correct segment encoding at non-1x speed, GIF encoding with lavfi current filters, strict filesize min/max rates, constant-quality two-pass skipping for x264/x265, crop selection reaching the right/bottom edges, Lua 5.5 config generation, deprecated mpv sub options, and x264 two-pass log cleanup.