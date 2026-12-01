-- Yabridge / Wine VST plugin windows: keep floating and disable animations/borders/blur
hl.window_rule({ match = { class = "^(yabridge-host.*)$" }, float = true, no_anim = true, border_size = 0, no_shadow = true, no_blur = true, rounding = 0 })

-- Standalone/bridged plugin GUI windows (e.g. Carla "(GUI)" windows)
hl.window_rule({ match = { title = "^(.* \\(GUI\\))$" }, float = true, no_anim = true, no_shadow = true, no_blur = true })

-- REAPER / DAW floating FX and plugin windows
hl.window_rule({ match = { title = "^(FX: .*|VST[23]?: .*|CLAP: .*)$" }, float = true, no_anim = true })
