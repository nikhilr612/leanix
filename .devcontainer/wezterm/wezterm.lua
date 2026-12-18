-- WezTerm config *inside* the container. Only the mux server reads it.
-- The client-side config (ssh_domains) lives in client/wezterm-client.lua in the repo.
local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- Keep panes alive when the client disconnects (default, made explicit).
config.exit_behavior = 'Hold'
config.scrollback_lines = 10000
config.default_prog = { '/usr/bin/zsh', '-l' }

return config
