monitor_dimensions!
mainPage = MainPage!
mp.add_key_binding(options.keybind, "display-webm-encoder", mainPage\show, {repeatable: false})
mp.register_event("file-loaded", mainPage\setupStartAndEndTimes)

mp.register_event "shutdown", ->
	for path, _ in pairs temp_files_to_clean
		msg.verbose "Cleaning up temporary file: #{path}"
		os.remove path

msg.verbose("Loaded mpv-webm script!")
emit_event("script-loaded")