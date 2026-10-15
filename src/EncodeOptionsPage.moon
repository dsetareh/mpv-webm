class Option
	-- If optType is a "bool" or an "int", @value is the boolean/integer value of the option.
	-- Additionally, when optType is an "int":
	--     - opts.step specifies the step on which the values are changed.
	--     - opts.min specifies a minimum value for the option.
	--     - opts.max specifies a maximum value for the option.
	--     - opts.altDisplayNames is a int->string dict, which contains alternative display names
	--       for certain values.
	-- If optType is a "list", @value is the index of the current option, inside opts.possibleValues.
	-- opts.possibleValues is a array in the format
	-- {
	--		{value, displayValue}, -- Display value can be omitted.
	-- 		{value}
	-- }
	-- setValue will be called for the constructor argument.
	-- visibleCheckFn is a function to check for visibility, it can be used to hide options based on rules
	new: (optType, displayText, value, opts, visibleCheckFn) =>
		@optType = optType
		@displayText = displayText
		@opts = opts
		@value = 1
		@visibleCheckFn = visibleCheckFn
		self\setValue(value)

	-- Whether we have a "previous" option (for left key)
	hasPrevious: =>
		switch @optType
			when "bool"
				return true
			when "int"
				if @opts.min
					return @value > @opts.min
				else
					return true
			when "list"
				return @value > 1

	-- Analogous of hasPrevious.
	hasNext: =>
		switch @optType
			when "bool"
				return true
			when "int"
				if @opts.max
					return @value < @opts.max
				else
					return true
			when "list"
				return @value < #@opts.possibleValues

	leftKey: =>
		switch @optType
			when "bool"
				@value = not @value
			when "int"
				@value -= @opts.step
				if @opts.min and @opts.min > @value
					@value = @opts.min
			when "list"
				@value -= 1 if @value > 1

	rightKey: =>
		switch @optType
			when "bool"
				@value = not @value
			when "int"
				@value += @opts.step
				if @opts.max and @opts.max < @value
					@value = @opts.max
			when "list"
				@value += 1 if @value < #@opts.possibleValues

	getValue: =>
		switch @optType
			when "bool"
				return @value
			when "int"
				return @value
			when "list"
				{value, _} = @opts.possibleValues[@value]
				return value

	setValue: (value) =>
		switch @optType
			when "bool"
				@value = value
			when "int"
				-- TODO Should we obey opts.min/max? Or just trust the script to do the right thing(tm)?
				@value = value
			when "list"
				set = false
				for i, possiblePair in ipairs @opts.possibleValues
					{possibleValue, _} = possiblePair
					if possibleValue == value
						set = true
						@value = i
						break
				if not set
					msg.warn("Tried to set invalid value #{value} to #{@displayText} option.")

	getDisplayValue: =>
		switch @optType
			when "bool"
				return @value and "yes" or "no"
			when "int"
				if @opts.altDisplayNames and @opts.altDisplayNames[@value]
					return @opts.altDisplayNames[@value]
				else
					return "#{@value}"
			when "list"
				{value, displayValue} = @opts.possibleValues[@value]
				return displayValue or value

	draw: (ass, selected) =>
		if selected
			ass\append("#{bold(@displayText)}: ")
		else
			ass\append("#{@displayText}: ")
		-- left arrow unicode
		ass\append("◀ ") if self\hasPrevious!
		ass\append(self\getDisplayValue!)
		-- right arrow unicode
		ass\append(" ▶") if self\hasNext!
		ass\append("\\N")

	-- Check if this option should be visible by calling its visibleCheckFn
	optVisible: =>
		if self.visibleCheckFn == nil
			return true
		else
			return self.visibleCheckFn!

class EncodeOptionsPage extends Page
	new: (callback) =>
		@callback = callback
		@currentOption = 1
		-- TODO this shouldn't be here.
		scaleHeightOpts =
			possibleValues: {{-1, "no"}, {144}, {240}, {360}, {480}, {540}, {720}, {768}, {900}, {1080}, {1440}, {1800}, {2160}, {4320}}
		filesizeOpts =
			step: 250
			min: 0
			altDisplayNames:
				[0]: "0 (constant quality)"
		
		crfOpts =
			step: 1
			min: -1
			max: 63
			altDisplayNames:
				[-1]: "disabled"

		fpsOpts =
			possibleValues: {{-1, "source"}, {1}, {5}, {10}, {15}, {24}, {30}, {48}, {50}, {60}, {120}, {144}, {240}}

		speedOpts =
			possibleValues: {{0.5, "0.5x"}, {0.75, "0.75x"}, {1, "1x"}, {1.25, "1.25x"}, {1.5, "1.5x"}, {1.75, "1.75x"}, {2, "2x"}, {2.5, "2.5x"}, {3, "3x"}, {3.5, "3.5x"}, {4, "4x"}, {5, "5x"}, {6, "6x"}, {7, "7x"}, {8, "8x"}, {9, "9x"}, {10, "10x"}}


		formatIds = {"av1", "hevc", "webm-vp9", "mp4", "mp4-nvenc", "mp4-compat", "webm-vp8", "gif", "webp", "mp3", "raw"}
		formatOpts =
			possibleValues: [{fId, formats[fId].displayName} for fId in *formatIds]

		gifDitherOpts =
			possibleValues: {{0, "bayer_scale 0"}, {1, "bayer_scale 1"},
			{2, "bayer_scale 2"}, {3, "bayer_scale 3"}, {4, "bayer_scale 4"}, {5, "bayer_scale 5"}, {6, "sierra2_4a"}}

		gifQualityPresetOpts =
			possibleValues: {{"high", "High (256 colors)"}, {"balanced", "Balanced (128 colors)"}, {"small", "Small (64 colors)"}}
		webpQualityOpts =
			step: 5
			min: 0
			max: 100
		webpFpsOpts =
			possibleValues: {{-1, "source"}, {5}, {10}, {15}, {24}, {30}, {60}}
		webpEffortOpts =
			possibleValues: {{0, "0 (fastest)"}, {1}, {2}, {3}, {4}, {5}, {6, "6 (smallest)"}}

		mp4PresetOpt =
			possibleValues: {{0, "veryfast"}, {1, "faster"}, {2, "fast"}, {3, "medium"}, {4, "slow"}, {5, "slower"}, {6, "veryslow"}}
		nvencPresetOpt =
			possibleValues: {{1, "P1"}, {2, "P2"}, {3, "P3"}, {4, "P4"}, {5, "P5"}, {6, "P6"}, {7, "P7"}}

		-- This could be a dict instead of a array of pairs, but order isn't guaranteed
		-- by dicts on Lua.
		@options = {
			{"output_format", Option("list", "Output Format", options.output_format, formatOpts)}
			-- {"twopass", Option("bool", "Two Pass", options.twopass)},
			-- {"apply_current_filters", Option("bool", "Apply Current Video Filters", options.apply_current_filters)}
			{"scale_height", Option("list", "Scale Height", options.scale_height, scaleHeightOpts)},
			-- {"strict_filesize_constraint", Option("bool", "Strict Filesize Constraint", options.strict_filesize_constraint)},
			-- {"write_filename_on_metadata", Option("bool", "Write Filename on Metadata", options.write_filename_on_metadata)},
			-- {"target_filesize", Option("int", "Target Filesize", options.target_filesize, filesizeOpts)},
			{"crf", Option("int", "CRF", options.crf, crfOpts, -> @options[1][2]\getValue! != "gif" and @options[1][2]\getValue! != "webp")},
			{"fps", Option("list", "FPS", options.fps, fpsOpts)},
			{"video_speed", Option("list", "Video Speed", options.video_speed, speedOpts, -> @options[1][2]\getValue! == "mp4" or @options[1][2]\getValue! == "mp4-compat" or @options[1][2]\getValue! == "gif" or @options[1][2]\getValue! == "webp")},
			{"mp4_preset", Option("list", "Preset", options.mp4_preset, mp4PresetOpt, -> @options[1][2]\getValue! == "mp4" or @options[1][2]\getValue! == "mp4-compat")},
			{"nvenc_preset", Option("list", "Preset", options.nvenc_preset, nvencPresetOpt, -> @options[1][2]\getValue! == "mp4-nvenc")},
			{"gif_quality_preset", Option("list", "GIF Quality", options.gif_quality_preset, gifQualityPresetOpts, -> @options[1][2]\getValue! == "gif")},
			{"gif_dither", Option("list", "GIF Dither Type", options.gif_dither, gifDitherOpts, -> @options[1][2]\getValue! == "gif")},
			{"webp_quality", Option("int", "WebP Quality", options.webp_quality, webpQualityOpts, -> @options[1][2]\getValue! == "webp")},
			{"webp_fps", Option("list", "WebP FPS", options.webp_fps, webpFpsOpts, -> @options[1][2]\getValue! == "webp")},
			{"webp_lossless", Option("bool", "WebP Lossless", options.webp_lossless, nil, -> @options[1][2]\getValue! == "webp")},
			{"webp_effort", Option("list", "WebP Effort", options.webp_effort, webpEffortOpts, -> @options[1][2]\getValue! == "webp")},
			-- {"force_square_pixels", Option("bool", "Force Square Pixels", options.force_square_pixels)},
		}
		@lastFormat = @options[1][2]\getValue!

		@keybinds =
			"LEFT": self\leftKey
			"RIGHT": self\rightKey
			"UP": self\prevOpt
			"DOWN": self\nextOpt
			"ENTER": self\confirmOpts
			"ESC": self\cancelOpts

	getCurrentOption: =>
		return @options[@currentOption][2]

	leftKey: =>
		(self\getCurrentOption!)\leftKey!
		self\onFormatChange!
		self\draw!

	rightKey: =>
		(self\getCurrentOption!)\rightKey!
		self\onFormatChange!
		self\draw!

	onFormatChange: =>
		format = @options[1][2]\getValue!
		if format == @lastFormat
			return

		if format == "gif" or format == "webp"
			scaleOpt = @options[2][2]
			if scaleOpt.value == 1
				scaleOpt\setValue(360)
			elseif scaleOpt.value > 5
				scaleOpt\setValue(480)

		@lastFormat = format


	prevOpt: =>
		for i = @currentOption - 1, 1, -1
			if @options[i][2]\optVisible!
				@currentOption = i
				break
		self\draw!

	nextOpt: =>
		for i = @currentOption + 1, #@options
			if @options[i][2]\optVisible!
				@currentOption = i
				break
		self\draw!

	confirmOpts: =>
		for _, optPair in ipairs @options
			{optName, opt} = optPair
			-- Set the global options object.
			options[optName] = opt\getValue!
		self\hide!
		self.callback(true)

	cancelOpts: =>
		self\hide!
		self.callback(false)

	draw: =>
		window_w, window_h = mp.get_osd_size()
		ass = assdraw.ass_new()
		ass\new_event()
		self\setup_text(ass)
		ass\append("\\N\\N")
		for i, optPair in ipairs @options
			opt = optPair[2]
			if opt\optVisible!
				opt\draw(ass, @currentOption == i)
		mp.set_osd_ass(window_w, window_h, ass.text)
