local options = {
	-- Defaults to shift+w
	keybind = "W",
	-- If empty, saves on the same directory of the playing video.
	-- A starting "~" will be replaced by the home dir.
	-- This field is delimited by double-square-brackets - [[ and ]] - instead of
	-- quotes, because Windows users might run into a issue when using
	-- backslashes as a path separator. Examples of valid inputs for this field
	-- would be: [[]] (the default, empty value), [[C:\Users\John]] (on Windows),
	-- and [[/home/john]] (on Unix-like systems eg. Linux).
	-- The [[]] delimiter is not needed when using from a configuration file
	-- in the script-opts folder.
	output_directory = [[]],
	run_detached = false,
	-- Template string for the output file
	-- %f - Filename, with extension
	-- %F - Filename, without extension
	-- %T - Media title, if it exists, or filename, with extension (useful for some streams, such as YouTube).
	-- %s, %e - Start and end time, with milliseconds
	-- %S, %E - Start and end time, without milliseconds
	-- %M - "-audio", if audio is enabled, empty otherwise
	-- %R - "-(height)p", where height is the video's height, or scale_height, if it's enabled.
	-- More specifiers are supported, see https://mpv.io/manual/master/#options-screenshot-template
	-- Property expansion is supported (with %{} at top level, ${} when nested), see https://mpv.io/manual/master/#property-expansion
	output_template = "CLIP_%F-[%s-%e]",
	-- Scale video to a certain height, keeping the aspect ratio. -1 disables it.
	scale_height = -1,
	-- Change the FPS of the output video, dropping or duplicating frames as needed.
	-- -1 means the FPS will be unchanged from the source.
	fps = -1,
	-- Target filesize, in kB. This will be used to calculate the bitrate
	-- used on the encode. If this is set to <= 0, the video bitrate will be set
	-- to 0, which might enable constant quality modes, depending on the
	-- video codec that's used (VP8 and VP9, for example).
	target_filesize = 0,
	-- If true, will use stricter flags to ensure the resulting file doesn't
	-- overshoot the target filesize. Not recommended, as constrained quality
	-- mode should work well, unless you're really having trouble hitting
	-- the target size.
	strict_filesize_constraint = false,
	strict_bitrate_multiplier = 1,
	-- In kilobits.
	strict_audio_bitrate = 128,
	-- Sets the output format, from a few predefined ones.
	-- Currently we have:
	-- av1
	-- hevc
	-- webm-vp9 (libvpx-vp9/libopus)
	-- mp4 (h264/AAC)
	-- mp4-compat (same as above, but with better compatibility across devices)
	-- mp4-nvenc (h264-NVENC/AAC)
	-- webm-vp8 (libvpx/libvorbis)
	-- gif
	-- webp (animated, libwebp)
	-- mp3 (libmp3lame)
	-- and raw (rawvideo/pcm_s16le).
	output_format = "mp4",
	twopass = false,
	-- If set, applies the video filters currently used on the playback to the encode.
	apply_current_filters = false,
	-- If set, writes the video's filename to the "Title" field on the metadata.
	write_filename_on_metadata = false,
	-- Set the number of encoding threads, for codecs libvpx and libvpx-vp9
	threads = 24,
	additional_flags = "",
	-- Constant Rate Factor (CRF). The value meaning and limits may change,
	-- from codec to codec. Set to -1 to disable.
	crf = 22,
	-- Useful for flags that may impact output filesize, such as qmin, qmax etc
	-- Won't be applied when strict_filesize_constraint is on.
	non_strict_additional_flags = "",
	-- Display the encode progress, in %. Requires run_detached to be disabled.
	-- On Windows, it shows a cmd popup. "auto" will display progress on non-Windows platforms.
	display_progress = "yes",
	-- The font size used in the menu. Isn't used for the notifications (started encode, finished encode etc)
	font_size = 40,
	margin = 10,
	message_duration = 5,
	-- gif dither mode, 0-5 for bayer w/ bayer_scale 0-5, 6 for paletteuse default (sierra2_4a)
	gif_dither = 2,
	-- GIF quality preset: "high", "balanced", or "small"
	-- high: 256 colors, source fps, no gifsicle (best quality, larger files)
	-- balanced: 128 colors, 15 fps, gifsicle lossy=30 (good balance, ~5MB for 5s)
	-- small: 64 colors, 10 fps, gifsicle lossy=60 (smallest files, lower quality)
	gif_quality_preset = "balanced",
	-- Advanced GIF overrides (set to non-default to override preset)
	-- max_colors: 0 = use preset, 32-256 = override palette size
	gif_max_colors = 0,
	-- fps: 0 = use preset, -1 = source fps, 1-60 = override fps
	gif_fps = 0,
	-- dither_mode: "" = use preset, "bayer", "floyd_steinberg", "sierra2", "none"
	gif_dither_mode = "",
	-- gifsicle_lossy: -1 = use preset, 0-200 = override (0 = disabled, higher = more compression)
	gif_gifsicle_lossy = -1,
	-- Max duration warning for GIFs (seconds)
	gif_max_duration = 30,
	-- Animated WebP quality (0-100, higher = better quality and bigger file)
	webp_quality = 75,
	-- FPS cap for animated WebP output. Every WebP frame is a full image, so a
	-- lower FPS means much smaller files. -1 uses the source FPS.
	webp_fps = 15,
	-- Encode WebP losslessly (pixel-perfect, much larger files; best for
	-- screen content). In lossless mode the quality value acts as an
	-- effort/speed trade-off instead of a fidelity knob.
	webp_lossless = false,
	-- WebP encoder effort, 0-6. Higher compresses better per quality level,
	-- but is slower. 6 is the maximum.
	webp_effort = 6,
	-- Force square pixels on output video
	-- Some players like recent Firefox versions display videos with non-square pixels with wrong aspect ratio
	force_square_pixels = false,
	-- {{0, "veryfast"}, {1, "faster"}, {2, "fast"}, {3, "medium"}, {4, "slow"}, {5, "slower"}, {6, "veryslow"}}
	-- only for mp4 and mp4-compat
	mp4_preset = 3,
	-- corresponds to nvenc P1-P7 presets
	nvenc_preset = 7,
	video_speed = 1,
	-- AV1 NVENC specific options for maximum compression
	-- Preset: p1 (fastest) to p7 (slowest/best quality)
	av1_preset = "p7",
	-- Number of B-frames (0-5, more = better compression)
	av1_bframes = 5,
	-- Rate control lookahead (0-64, higher = better rate control)
	av1_lookahead = 64,
	-- GOP size for compression (higher = fewer I-frames = better compression)
	av1_gop_size = 300,
}

mpopts.read_options(options)
