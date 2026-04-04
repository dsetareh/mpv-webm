class AV1 extends Format
	new: =>
		@displayName = "AV1 (NVENC)"
		@supportsTwopass = true
		@videoCodec = "av1_nvenc"
		@audioCodec = "aac"
		@outputExtension = "mp4"
		@acceptsBitrate = true
		@usesCQ = true

	getFlags: =>
		msg.verbose("Getting AV1 flags...")
		{
			"--ovcopts-add=preset=#{options.av1_preset}",
			"--ovcopts-add=rc=vbr",
			"--ovcopts-add=tune=hq",
			"--ovcopts-add=multipass=fullres",
			"--ovcopts-add=spatial-aq=1",
			"--ovcopts-add=temporal-aq=1",
			"--ovcopts-add=aq-strength=15",
			"--ovcopts-add=bf=#{options.av1_bframes}",
			"--ovcopts-add=b_ref_mode=middle",
			"--ovcopts-add=rc-lookahead=#{options.av1_lookahead}",
			"--ovcopts-add=g=#{options.av1_gop_size}",
			"--ovcopts-add=strict_gop=1",
			"--ovcopts-add=cq=#{options.crf}"
		}

formats["av1"] = AV1!
