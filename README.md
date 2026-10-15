# custom mpv-webm
my improved version of https://github.com/ekisu/mpv-webm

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