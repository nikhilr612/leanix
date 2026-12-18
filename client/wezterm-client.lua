-- Client-side WezTerm snippet: merge into ~/.config/wezterm/wezterm.lua on the
-- machine you connect FROM. It defines SSH domains whose panes live in the
-- container's wezterm-mux-server, so they survive disconnects (like tmux).
--
--   wezterm connect leanix-local        -- container on this machine
--   wezterm connect leanix-codespace    -- a GitHub codespace (see README)
--
-- The client and the container must run the same WezTerm version
-- (WEZTERM_VERSION in .devcontainer/Dockerfile).
local wezterm = require 'wezterm'
local config = wezterm.config_builder()

config.ssh_domains = {
  {
    -- Local devcontainer: sshd is published on 127.0.0.1:2222.
    name = 'leanix-local',
    remote_address = '127.0.0.1:2222',
    username = 'vscode',
    multiplexing = 'WezTerm',
    remote_wezterm_path = '/usr/bin/wezterm',
    default_prog = { '/usr/bin/zsh', '-l' },
    ssh_option = {
      -- The container gets a fresh host key on every rebuild.
      stricthostkeychecking = 'no',
      userknownhostsfile = '/dev/null',
    },
  },
  {
    -- GitHub Codespace: run `gh codespace ssh --config >> ~/.ssh/codespaces`
    -- and `Include ~/.ssh/codespaces` from ~/.ssh/config, then put the Host
    -- name it prints here.
    name = 'leanix-codespace',
    remote_address = 'cs.REPLACE-WITH-CODESPACE-NAME.main',
    multiplexing = 'WezTerm',
    remote_wezterm_path = '/usr/bin/wezterm',
    default_prog = { '/usr/bin/zsh', '-l' },
  },
}

-- Leader-key shortcuts for the Lean layout (leader = CTRL-a).
config.leader = { key = 'a', mods = 'CTRL', timeout_milliseconds = 1000 }
config.keys = {
  -- Split right and run lean-tui in the new pane.
  { key = 'i', mods = 'LEADER', action = wezterm.action.SplitPane {
      direction = 'Right', size = { Percent = 40 },
      command = { args = { 'lean-tui' } },
  } },
  { key = 'h', mods = 'LEADER', action = wezterm.action.ActivatePaneDirection 'Left' },
  { key = 'l', mods = 'LEADER', action = wezterm.action.ActivatePaneDirection 'Right' },
  { key = 'a', mods = 'LEADER|CTRL', action = wezterm.action.SendKey { key = 'a', mods = 'CTRL' } },
}

return config
