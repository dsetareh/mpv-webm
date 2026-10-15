class WebP extends Format
	new: =>
		@displayName = "WebP"
		@supportsTwopass = false
		@videoCodec = "libwebp"
		@audioCodec = ""
		@outputExtension = "webp"
		@acceptsBitrate = false
		-- libwebp has no CRF mode; quality is 0-100 via the "quality" option,
		-- so mark this as a CQ-style format to skip the generic CRF flag.
		@usesCQ = true

	getFlags: =>
		{
			"--ovcopts-add=quality=#{options.webp_quality}",
			"--ovcopts-add=lossless=#{options.webp_lossless and 1 or 0}",
			-- Encoder effort 0-6; higher compresses better per quality level, but slower.
			"--ovcopts-add=compression_level=#{options.webp_effort}",
			-- Muxer option: loop count, 0 = loop forever. Default 1 plays the
			-- animation a single time and then stops.
			"--ofopts-add=loop=0",
		}

	getPostFilters: =>
		filters = {}
		-- Speed up/slow down the animation like the GIF format does: warp the
		-- timestamps, then let the fps cap below resample the sped-up stream.
		if options.video_speed != 1
			append(filters, {"setpts=#{1.0 / options.video_speed}*PTS"})
		-- Every WebP frame is an independent image (the webp muxer stitches
		-- single-frame WebP files, there is no inter-frame compression), so the
		-- frame rate is the main size lever. Cap it like the GIF presets do,
		-- unless the user set a global fps.
		if options.fps <= 0 and options.webp_fps > 0
			append(filters, {"fps=#{options.webp_fps}"})
		return filters

formats["webp"] = WebP!
