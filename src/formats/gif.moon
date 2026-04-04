-- GIF quality preset configurations
-- Each preset defines: max_colors, fps, dither_mode, gifsicle_lossy
gif_presets = {
	high: {
		max_colors: 256,
		fps: -1,  -- -1 means use source fps
		dither_mode: "floyd_steinberg",
		gifsicle_lossy: 0  -- 0 means disabled
	},
	balanced: {
		max_colors: 128,
		fps: 15,
		dither_mode: "bayer",
		gifsicle_lossy: 30
	},
	small: {
		max_colors: 64,
		fps: 10,
		dither_mode: "bayer",
		gifsicle_lossy: 60
	}
}

-- Helper function to get effective GIF settings (preset or override)
get_gif_settings = ->
	preset_name = options.gif_quality_preset or "balanced"
	preset = gif_presets[preset_name] or gif_presets.balanced
	
	-- Use override values if set, otherwise use preset values
	max_colors = options.gif_max_colors
	if max_colors == 0
		max_colors = preset.max_colors
	
	fps = options.gif_fps
	if fps == 0
		fps = preset.fps
	
	dither_mode = options.gif_dither_mode
	if dither_mode == "" or dither_mode == nil
		dither_mode = preset.dither_mode
	
	gifsicle_lossy = options.gif_gifsicle_lossy
	if gifsicle_lossy == -1
		gifsicle_lossy = preset.gifsicle_lossy
	
	return {
		max_colors: max_colors,
		fps: fps,
		dither_mode: dither_mode,
		gifsicle_lossy: gifsicle_lossy
	}

class GIF extends Format
	new: =>
		@displayName = "GIF"
		@supportsTwopass = false
		@videoCodec = "gif"
		@audioCodec = ""
		@outputExtension = "gif"
		@acceptsBitrate = false

	postCommandModifier: (command, region, startTime, endTime) =>
		new_command = {}
		
		-- Get effective GIF settings from preset/overrides
		gif_settings = get_gif_settings!

		start_ts = seconds_to_time_string(startTime, false, true)
		end_ts = seconds_to_time_string(endTime, false, true)
		-- Escape hell...
		start_ts = start_ts\gsub(":", "\\\\:")
		end_ts = end_ts\gsub(":", "\\\\:")

		-- Need to use both trim and --start/--end
		cfilter = "[vid1]trim=start=#{start_ts}:end=#{end_ts}[vidtmp];"

		-- We iterate over commands in the order they are.
		-- The order is OK except for deinterlace which needs to be applied first:
		if mp.get_property("deinterlace") == "yes"
			cfilter = cfilter .. "[vidtmp]yadif=mode=1[vidtmp];"

		-- Track if fps filter was already applied
		fps_applied = false

		-- Remove vf-add commands and prepare a complex filter
		for _, v in ipairs command
			-- Other possible vf commands may be OK, but only convert fps, scale, crop, rotate and eq for now
			if v\match("^%-%-vf%-add=lavfi%-scale") or v\match("^%-%-vf%-add=lavfi%-crop") or
				   v\match("^%-%-vf%-add=lavfi%-eq")
				n = v\gsub("^%-%-vf%-add=", "")\gsub("^lavfi%-", "")
				cfilter = cfilter .. "[vidtmp]#{n}[vidtmp];"
			else if v\match("^%-%-vf%-add=fps")
				-- Track that fps was applied, but we'll override with preset fps if needed
				fps_applied = true
				-- Skip the fps filter here, we'll apply our own below
				continue
			else if v\match("^%-%-video%-rotate=90")
				cfilter = cfilter .. "[vidtmp]transpose=1[vidtmp];"
			else if v\match("^%-%-video%-rotate=270")
				cfilter = cfilter .. "[vidtmp]transpose=2[vidtmp];"
			else if v\match("^%-%-video%-rotate=180")
				cfilter = cfilter .. "[vidtmp]transpose=1[vidtmp];[vidtmp]transpose=1[vidtmp];"
			else if v\match("^%-%-deinterlace=")
				-- Drop deinterlace option, yadif filter applied added above instead
				continue
			else
				-- Copy rest of the commands as they are (some might break palette use)
				append(new_command, {v})
				continue

		-- Apply speed filter if video_speed is not 1
		-- Use setpts to adjust timestamps, then fps filter to regenerate proper frame timing
		if options.video_speed != 1
			cfilter = cfilter .. "[vidtmp]setpts=#{1.0 / options.video_speed}*PTS[vidtmp];"
			-- Use fps filter to regenerate proper timestamps after setpts
			-- Use preset fps or source fps
			fps_value = gif_settings.fps > 0 and gif_settings.fps or mp.get_property_number("container-fps", 30)
			cfilter = cfilter .. "[vidtmp]fps=#{fps_value}[vidtmp];"
		else if gif_settings.fps > 0
			-- Apply preset fps if not already applied and video_speed is 1
			cfilter = cfilter .. "[vidtmp]fps=#{gif_settings.fps}[vidtmp];"

		-- complete the complex filter with split->palettegen->paletteuse
		cfilter = cfilter .. "[vidtmp]split[topal][vidf];"
		
		-- Apply max_colors to palettegen
		cfilter = cfilter .. "[topal]palettegen=max_colors=#{gif_settings.max_colors}[pal];"

		-- Build paletteuse with dithering settings
		cfilter = cfilter .. "[vidf][pal]paletteuse=diff_mode=rectangle"
		
		-- Apply dithering based on dither_mode setting
		dither_mode = gif_settings.dither_mode
		if dither_mode == "bayer"
			-- Use bayer dithering with the existing gif_dither option for bayer_scale
			bayer_scale = options.gif_dither
			if bayer_scale == 6
				bayer_scale = 2  -- Default bayer_scale if set to sierra2_4a
			cfilter = cfilter .. ":dither=bayer:bayer_scale=#{bayer_scale}"
		else if dither_mode == "floyd_steinberg"
			cfilter = cfilter .. ":dither=floyd_steinberg"
		else if dither_mode == "sierra2"
			cfilter = cfilter .. ":dither=sierra2"
		else if dither_mode == "none"
			cfilter = cfilter .. ":dither=none"
		else
			-- Default: use existing gif_dither behavior for backwards compatibility
			if options.gif_dither != 6
				cfilter = cfilter .. ":dither=bayer:bayer_scale=#{options.gif_dither}"
		
		cfilter = cfilter .. "[vo]"

		append(new_command, { "--lavfi-complex=#{cfilter}" })

		return new_command

	-- Returns gifsicle settings for post-processing
	getGifsicleSettings: =>
		gif_settings = get_gif_settings!
		if gif_settings.gifsicle_lossy > 0
			return {
				lossy: gif_settings.gifsicle_lossy,
				enabled: true
			}
		return { enabled: false }

formats["gif"] = GIF!
