# leanix

A portable Lean 4 + Mathlib development environment in a container. You can
use it from **VS Code**, from **GitHub Codespaces**, or over **SSH with Helix
and WezTerm**, so you aren't tied to a VS Code interface.

* **Lean** `v4.37.0` with **Mathlib** `v4.37.0`. The Mathlib cache is fetched
  and the project built when the container is created.
* **VS Code** with the `leanprover.lean4` extension and its usual infoview.
* **Helix** with a terminal infoview, [lean-tui], fed by [lean-prism], and Lean
  Unicode input (`\to` → `→`, `\N` → `ℕ`, `\<>` → `⟨⟩`) through [hx-scls].
* **SSH** on port 2222 (keys only) and a **WezTerm** mux server, so panes stay
  open after you disconnect.
* zsh + oh-my-zsh, gh, just, lazygit, tmux, ripgrep, fd and fzf.

Prebuilt image: `ghcr.io/nikhilr612/leanix-dev` (tags `4.37.0`, `latest`).

---

## Quick start

Replace `~/.ssh/id_ed25519.pub` with your public key if yours is elsewhere.

### GitHub Codespaces (CLI)

Needs the [GitHub CLI](https://cli.github.com) with the `codespace` scope:

```sh
gh auth refresh -h github.com -s codespace
```

Create a codespace. With the first config the image is built from the
Dockerfile (10–20 min unless prebuilds are enabled). The second pulls the
prebuilt image.

```sh
gh codespace create -R nikhilr612/leanix -b main \
  --devcontainer-path .devcontainer/devcontainer.json

gh codespace create -R nikhilr612/leanix -b main \
  --devcontainer-path .devcontainer/prebuilt/devcontainer.json
```

Connect:

```sh
gh codespace ssh                                  # pick the codespace when prompted
gh codespace ssh --config > ~/.ssh/codespaces     # for plain ssh and WezTerm
```

For the second command, add `Include ~/.ssh/codespaces` at the top of
`~/.ssh/config`. Then `ssh <Host from that file>` works.

Inside the codespace:

```sh
cd /workspaces/leanix
lean-dev Leanix/Basic.lean     # Helix + lean-tui side by side
```

When you're done, run `gh codespace stop` or `gh codespace delete`.

### Docker or Podman, with the devcontainer CLI

This applies `devcontainer.json` (port, startup scripts, environment) the same
way VS Code does.

```sh
git clone https://github.com/nikhilr612/leanix && cd leanix
npm install -g @devcontainers/cli     # Node 22+; on Node 18 use @devcontainers/cli@0.80.3
export LEANIX_SSH_PUBKEY="$(cat ~/.ssh/id_ed25519.pub)"
```

Docker:

```sh
devcontainer up --workspace-folder . \
  --config .devcontainer/prebuilt/devcontainer.json
```

Rootless Podman also needs `--userns=keep-id`, so the mounted folder stays
writable:

```sh
sed -i 's|"overrideCommand": false,|&\n  "runArgs": ["--userns=keep-id"],|' \
  .devcontainer/prebuilt/devcontainer.json
devcontainer up --docker-path podman --workspace-folder . \
  --config .devcontainer/prebuilt/devcontainer.json
```

Then:

```sh
ssh -p 2222 vscode@127.0.0.1
```

To build the image locally instead of pulling it, use
`--config .devcontainer/devcontainer.json`.

### Docker or Podman, plain

The image works without any devcontainer tooling.

```sh
git clone https://github.com/nikhilr612/leanix && cd leanix
```

Docker:

```sh
docker run -d --name leanix -p 127.0.0.1:2222:2222 \
  -e LEANIX_SSH_PUBKEY="$(cat ~/.ssh/id_ed25519.pub)" \
  -v "$PWD":/workspaces/leanix -w /workspaces/leanix \
  ghcr.io/nikhilr612/leanix-dev:latest
docker exec leanix bash .devcontainer/on-create.sh   # Mathlib cache + build, once
```

Rootless Podman:

```sh
podman run -d --name leanix -p 127.0.0.1:2222:2222 --userns=keep-id \
  -e LEANIX_SSH_PUBKEY="$(cat ~/.ssh/id_ed25519.pub)" \
  -v "$PWD":/workspaces/leanix:Z -w /workspaces/leanix \
  ghcr.io/nikhilr612/leanix-dev:latest
podman exec leanix bash .devcontainer/on-create.sh   # Mathlib cache + build, once
```

Then:

```sh
ssh -p 2222 vscode@127.0.0.1
```

The container user is `vscode` (uid 1000). With rootful Docker, the cloned
folder must be writable by uid 1000. With rootless Podman, `--userns=keep-id`
maps it to your own user.

To stop and remove the container: `docker rm -f leanix` (or `podman rm -f leanix`).

### VS Code

Install the Dev Containers extension, open the cloned folder, and run **Dev
Containers: Reopen in Container**. Pick **leanix (Lean 4, prebuilt image)** to
pull the image, or **leanix (Lean 4)** to build it.

---

## Working in the container

### Helix + lean-tui

```sh
lean-dev Leanix/Basic.lean
```

This opens Helix with lean-tui in a pane to the right. It uses a WezTerm split
inside a WezTerm pane, a tmux split inside tmux, and a new tmux session
otherwise.

```
 Helix ──LSP──► lean-prism serve ──► lake serve --plugin=LeanPrism.so
   │                                   │
   └─ scls (unicode completions)       └─TCP 9742-9842──► lean-tui
```

* `lean-prism serve` replaces `lake serve` in Helix. It runs the real Lean
  server with the Lean-Prism plugin loaded, which is prebuilt in the image. So
  diagnostics, hover and goto work as usual, and the goal and proof graph at
  the cursor are sent to lean-tui.
* **lean-tui refreshes on LSP requests, not on cursor moves.** Press `space k`
  (hover), `space h` (highlight) or `C-g`, or type in insert mode.
* `C-r` restarts the Lean server (for example after `lake update`).
* Unicode input uses the same abbreviation table as the VS Code extension. It
  is case-sensitive (`\N` gives `ℕ`, `\n` doesn't), and the exact match is
  listed first. Bracket pairs such as `\<>` put the cursor between the brackets.

Shell aliases: `lb` (`lake build`), `lu` (`lake update && lake exe cache get`)
and `lg` (lazygit).

### WezTerm

Merge [`client/wezterm-client.lua`](client/wezterm-client.lua) into
`~/.config/wezterm/wezterm.lua` on your own machine:

```sh
wezterm connect leanix-local        # container on this machine (port 2222)
wezterm connect leanix-codespace    # set remote_address to your codespace's Host first
```

Panes live in the container's mux server, so they keep running after you
disconnect. `C-a i` splits off a lean-tui pane.

The client and the container must run the same WezTerm version: the image has
`20240203-110809-5046fc22`, the latest stable release (`WEZTERM_VERSION` in
the Dockerfile).

### SSH shortcut

```sshconfig
# ~/.ssh/config
Host leanix
    HostName 127.0.0.1
    Port 2222
    User vscode
    # each new container has new host keys
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
```

sshd runs as `vscode` and accepts keys only. `LEANIX_SSH_PUBKEY` (one key per
line) is added to `~/.ssh/authorized_keys` at start. Host keys are generated
per container, and none are baked into the image. Set `LEANIX_SSHD=0` to
skip sshd.

---

## Versions

| Component | Version | Source |
| --- | --- | --- |
| Lean | v4.37.0 | `lean-toolchain`, `LEAN_VERSION` |
| Mathlib | v4.37.0 | `lakefile.toml` |
| lean-prism | branch `lean/v4.37.0` | [lean-prism] fork |
| lean-tui | 1.2.0 | Codeberg release |
| scls | 0.1.3 | [hx-scls] |
| Helix | 25.07.1 | GitHub release |
| WezTerm | 20240203-110809-5046fc22 | GitHub release |
| gh / just / lazygit | 2.108.0 / 1.59.0 / 0.68.0 | GitHub releases |

Every download is pinned to a version and checked against its SHA-256.

### Why Lean 4.37.0, and how to bump it

Lean 4.37.0 is the newest Lean with a Mathlib release (4.37.1 has none yet).

lean-prism works with **exactly one** Lean version, because its plugin is
native code loaded into the Lean server, and Lean has no stable binary
interface between releases. With a different version, `lean-prism serve` falls
back to plain `lake serve`: Helix keeps working, but lean-tui stays empty.
Bumping usually only needs a toolchain change (4.35.0 → 4.37.0 needed no
source edits).

1. In the [lean-prism] fork, branch `lean/v<new>` from the previous one,
   update `lean-toolchain`, then run `lake build lean-prism lean-server-plugin`
   and `lake test`.
2. Here, update `lean-toolchain`, Mathlib's `rev` in `lakefile.toml`,
   `LEAN_VERSION` in the Dockerfile and `devcontainer.json`, and
   `LEAN_PRISM_REV` in the Dockerfile. The image build fails if lean-prism and
   `LEAN_VERSION` disagree.
3. Push to `main`. The [Image workflow](.github/workflows/image.yml) builds
   amd64 and arm64 and publishes `leanix-dev:<lean-version>`, `latest` and
   `sha-<commit>`. Then update the tag in `prebuilt/devcontainer.json`.

---

## Layout

```
.devcontainer/
  Dockerfile              the image
  devcontainer.json       VS Code / Codespaces / CLI config, builds the image
  prebuilt/               same config, pulls ghcr.io/nikhilr612/leanix-dev
  on-create.sh            Mathlib cache (with retries) + lake build
  post-create.sh          prints how to get started
  bin/leanix-entrypoint   host keys, authorized_keys, starts sshd
  bin/lean-dev            Helix + lean-tui split
  sshd/sshd_config        sshd on 2222 as vscode, keys only
  helix/                  ~/.config/helix/{config,languages}.toml
  shell/zshrc             ~/.zshrc (oh-my-zsh, aliases)
  wezterm/wezterm.lua     mux-server config
  gen-unicode-input.py    vscode-lean4 abbreviations.json -> scls table
.github/workflows/image.yml   multi-arch build and push to ghcr.io
client/wezterm-client.lua     ssh_domains for your own machine
Leanix/Basic.lean             smoke test: goals, unicode input
```

## Troubleshooting

* **lean-tui says it's waiting.** Check Helix's status line for
  `lean-prism: Lean 4.37.0 … serving with …`, then press `space k` on a tactic.
  Logs: `~/.cache/helix/helix.log`, and `lean-tui --verbose` writes
  `~/.cache/lean-tui.log`.
* **"incompatible headers" or missing `.olean` files.** Run `lake build`, then
  `:lsp-restart` in Helix.
* **No completions for `\…`.** `hx --health lean` should list `scls`. The table
  is at `~/.config/helix/unicode-input/lean.toml`.
* **SSH refused.** Check that your key is in `LEANIX_SSH_PUBKEY`, then look at
  `~/.local/state/leanix-sshd/sshd.log` in the container.
* **`lake exe cache get` failed on create.** Rerun
  `bash .devcontainer/on-create.sh`.

## Credits

[lean-tui] and [lean-prism] by Willem Vanhulle,
[simple-completion-language-server] by estin, and the Lean abbreviation table
from [vscode-lean4].

[lean-tui]: https://codeberg.org/wvhulle/lean-tui
[lean-prism]: https://github.com/nikhilr612/lean-prism
[hx-scls]: https://github.com/nikhilr612/hx-scls
[simple-completion-language-server]: https://github.com/estin/simple-completion-language-server
[vscode-lean4]: https://github.com/leanprover/vscode-lean4

## License

MIT. See [LICENSE](LICENSE).
