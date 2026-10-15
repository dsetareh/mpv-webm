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
		-- GIF builds its own video filter graph, so it applies the speed
		-- trim/setpts itself; encode then skips the generic video speed flags.
		@handlesSpeedInFilterGraph = true

	postCommandModifier: (command, region, times) =>
		new_command = {}

		-- Get effective GIF settings from preset/overrides
		gif_settings = get_gif_settings!
		effective_fps_filter = gif_settings.fps > 0 and "fps=#{gif_settings.fps}" or nil

		start_ts = seconds_to_time_string(times.sourceStart, false, true)
		end_ts = seconds_to_time_string(times.sourceEnd, false, true)
		-- Escape hell...
		start_ts = start_ts\gsub(":", "\\\\:")
		end_ts = end_ts\gsub(":", "\\\\:")

		-- Need to use both trim and --start/--end
		cfilter = "[vid1]trim=start=#{start_ts}:end=#{end_ts}[vidtmp];"

		-- We iterate over commands in the order they are.
		-- The order is OK except for deinterlace which needs to be applied first:
		if mp.get_property("deinterlace") == "yes"
			cfilter = cfilter .. "[vidtmp]yadif=mode=1[vidtmp];"

		-- Remove vf-add commands and prepare a complex filter
		for _, v in ipairs command
			-- Other possible vf commands may be OK, but only convert fps, scale, crop, rotate and eq for now
			if v\match("^%-%-vf%-add=lavfi%-scale") or v\match("^%-%-vf%-add=lavfi%-crop") or
				   v\match("^%-%-vf%-add=lavfi%-eq")
				n = v\gsub("^%-%-vf%-add=", "")\gsub("^lavfi%-", "")
				cfilter = cfilter .. "[vidtmp]#{n}[vidtmp];"
			else if v\match("^%-%-vf%-add=fps")
				effective_fps_filter = v\gsub("^%-%-vf%-add=", "")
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

		-- Apply speed retime if needed: rebase to the selection origin, scale,
		-- then shift back so the graph output matches the encoder timeline.
		if times.speed != 1
			cfilter = cfilter .. "[vidtmp]setpts=(PTS-#{times.sourceStart}/TB)/#{times.speed}[vidtmp];"
			cfilter = cfilter .. "[vidtmp]setpts=PTS+#{times.sourceStart}/TB[vidtmp];"
			if effective_fps_filter == nil
				fps_value = get_source_fps!
				effective_fps_filter = "fps=#{fps_value}"
			cfilter = cfilter .. "[vidtmp]#{effective_fps_filter}[vidtmp];"
		else if effective_fps_filter != nil
			cfilter = cfilter .. "[vidtmp]#{effective_fps_filter}[vidtmp];"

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
