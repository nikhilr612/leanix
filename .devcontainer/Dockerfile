# syntax=docker/dockerfile:1.7
#
# Lean 4 dev image: VS Code (via the devcontainer) + Helix + lean-tui infoview,
# reachable over SSH with a WezTerm multiplexer.
#
# Everything version-sensitive is an ARG below. LEAN_VERSION must match the
# Lean version LEAN_PRISM_REV is built for (the build checks this), otherwise
# `lean-prism serve` falls back to plain `lake serve` and lean-tui stays empty.
# See README.md.

ARG LEAN_VERSION=4.37.0

# --------------------------------------------------------------------------
# scls: simple-completion-language-server (Unicode input for Helix), from the
# hx-scls fork: upstream + case-sensitive unicode input, exact-match-first
# ordering, and $CURSOR snippets for bracket pairs. Built from a pinned commit.
# --------------------------------------------------------------------------
FROM rust:1-bookworm AS scls
ARG SCLS_REPO=https://github.com/nikhilr612/hx-scls.git
ARG SCLS_REV=a4b980ed048de3010c782503f686f7293de21a1e
RUN cargo install --locked --root /out --git ${SCLS_REPO} --rev ${SCLS_REV}

# --------------------------------------------------------------------------
# Main image
# --------------------------------------------------------------------------
FROM mcr.microsoft.com/devcontainers/base:bookworm

LABEL org.opencontainers.image.source="https://github.com/nikhilr612/leanix" \
      org.opencontainers.image.description="Lean 4 and Mathlib in a container, ready for VS Code, Codespaces, or Helix over SSH." \
      org.opencontainers.image.licenses="MIT"

ARG LEAN_VERSION
ARG TARGETARCH
ARG HELIX_VERSION=25.07.1
ARG HELIX_SHA256_amd64=3f08e63ecd388fff657ad39722f88bb03dcf326f1f2da2700d99e1dc40ab2e8b
ARG HELIX_SHA256_arm64=ce23fa8d395e633e3e54c052012f11965d91d8d5c2bfa659685f50430b4f8175
# Must equal the WezTerm version on the machine you connect from: the
# multiplexer protocol refuses mismatched client/server versions.
ARG WEZTERM_VERSION=20240203-110809-5046fc22
ARG WEZTERM_SHA256_amd64=d3a5c97093fbc0a87e8f9616e44efc4c9503cfc495fd1cfe4ffeff88578d15f8
ARG WEZTERM_SHA256_arm64=351f8791c6e9561d687afa63834a2132de84800dad6e7c3d035cc6518d6c3744
ARG LEAN_TUI_VERSION=1.2.0
ARG LEAN_TUI_SHA256_amd64=cd13613966d120a0dc6c8385abb61dadd2ad83b0cd428c87a506e176f0212d02
ARG LEAN_TUI_SHA256_arm64=94186e733bdb5cf97374f2e66daf6b57fc54f2a82fbca8c5843ee70ce967db65
# lean-prism fork, branch lean/v4.37.0. For another LEAN_VERSION use a commit
# of the matching `lean/v<version>` branch.
ARG LEAN_PRISM_REPO=https://github.com/nikhilr612/lean-prism.git
ARG LEAN_PRISM_REV=f46f7bb606ed14b681d23c2ed8a624aecd437ac5
ARG LAZYGIT_VERSION=0.68.0
ARG LAZYGIT_SHA256_amd64=a6d8b2b1e193f5a51cd69d7f33009d38842e57740a38099deb0a2865cd7c58a4
ARG LAZYGIT_SHA256_arm64=13b33efd07da18bb72728c794aafbcd5a5f6dd21ad427a235e4edf161660ccce
ARG GH_VERSION=2.108.0
ARG GH_SHA256_amd64=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e
ARG GH_SHA256_arm64=46bb1b078dc84ce817b6a14dc1eeb3e1d7c7e6c16f61a84b73ed8a2f4466df02
ARG JUST_VERSION=1.59.0
ARG JUST_SHA256_amd64=409044617b6f06517c1035e55ca38c8c856ff8b650e41bc2aa1ef82d5903a23e
ARG JUST_SHA256_arm64=23871b1702bfd550fb5f901778fd4290ecf2ee034a45a889fbe96d89b188086d
ARG VSCODE_LEAN4_REV=99fbdb84384a8c54c3b5e48ab135b7f71395d60c

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates curl git xz-utils zstd python3 tmux ripgrep fd-find fzf \
      zsh less htop openssh-server tini \
 && rm -rf /var/lib/apt/lists/*

# Arch-specific names used by the download steps below.
# Columns: helix/lean-tui arch, wezterm .deb suffix ("-" = none).
RUN case "${TARGETARCH:-amd64}" in \
      amd64) echo "x86_64 -" ;; \
      arm64) echo "aarch64 .arm64" ;; \
      *) echo "unsupported arch ${TARGETARCH}" >&2; exit 1 ;; \
    esac > /etc/leanix-arch

# Helix, with its runtime (grammars + queries), from the official release.
RUN read -r HX_ARCH _ < /etc/leanix-arch \
 && ARCH="${TARGETARCH:-amd64}" && SUM_VAR="HELIX_SHA256_${ARCH}" \
 && curl -fsSL -o /tmp/helix.tar.xz \
      "https://github.com/helix-editor/helix/releases/download/${HELIX_VERSION}/helix-${HELIX_VERSION}-${HX_ARCH}-linux.tar.xz" \
 && echo "${!SUM_VAR}  /tmp/helix.tar.xz" | sha256sum -c - \
 && mkdir -p /opt/helix \
 && tar -xJf /tmp/helix.tar.xz -C /opt/helix --strip-components=1 \
 && ln -s /opt/helix/hx /usr/local/bin/hx \
 && rm /tmp/helix.tar.xz
ENV HELIX_RUNTIME=/opt/helix/runtime

# WezTerm: only `wezterm` (for `wezterm cli`) and `wezterm-mux-server` are used
# here, but they ship as one package.
RUN read -r _ DEB_SUFFIX < /etc/leanix-arch && DEB_SUFFIX="${DEB_SUFFIX#-}" \
 && ARCH="${TARGETARCH:-amd64}" && SUM_VAR="WEZTERM_SHA256_${ARCH}" \
 && curl -fsSL -o /tmp/wezterm.deb \
      "https://github.com/wezterm/wezterm/releases/download/${WEZTERM_VERSION}/wezterm-${WEZTERM_VERSION}.Debian12${DEB_SUFFIX}.deb" \
 && echo "${!SUM_VAR}  /tmp/wezterm.deb" | sha256sum -c - \
 && apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends /tmp/wezterm.deb \
 && rm -rf /var/lib/apt/lists/* /tmp/wezterm.deb

# lean-tui: static musl binary from the Codeberg release.
RUN read -r TUI_ARCH _ < /etc/leanix-arch \
 && ARCH="${TARGETARCH:-amd64}" && SUM_VAR="LEAN_TUI_SHA256_${ARCH}" \
 && curl -fsSL -o /tmp/lean-tui.tar.gz \
      "https://codeberg.org/wvhulle/lean-tui/releases/download/lean-tui-v${LEAN_TUI_VERSION}/lean-tui-${TUI_ARCH}-unknown-linux-musl.tar.gz" \
 && echo "${!SUM_VAR}  /tmp/lean-tui.tar.gz" | sha256sum -c - \
 && mkdir -p /tmp/lean-tui && tar -xzf /tmp/lean-tui.tar.gz -C /tmp/lean-tui \
 && install -m 0755 "$(find /tmp/lean-tui -type f -name lean-tui | head -n1)" /usr/local/bin/lean-tui \
 && rm -rf /tmp/lean-tui /tmp/lean-tui.tar.gz \
 && lean-tui --help > /dev/null

# lazygit, from the release tarball.
RUN ARCH="${TARGETARCH:-amd64}" && SUM_VAR="LAZYGIT_SHA256_${ARCH}" \
 && case "$ARCH" in amd64) LG_ARCH=x86_64 ;; arm64) LG_ARCH=arm64 ;; esac \
 && curl -fsSL -o /tmp/lazygit.tar.gz \
      "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_linux_${LG_ARCH}.tar.gz" \
 && echo "${!SUM_VAR}  /tmp/lazygit.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/lazygit.tar.gz -C /usr/local/bin lazygit \
 && rm /tmp/lazygit.tar.gz \
 && lazygit --version

# GitHub CLI, from the release tarball.
RUN ARCH="${TARGETARCH:-amd64}" && SUM_VAR="GH_SHA256_${ARCH}" \
 && curl -fsSL -o /tmp/gh.tar.gz \
      "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${ARCH}.tar.gz" \
 && echo "${!SUM_VAR}  /tmp/gh.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/gh.tar.gz -C /tmp \
 && install -m 0755 "/tmp/gh_${GH_VERSION}_linux_${ARCH}/bin/gh" /usr/local/bin/gh \
 && rm -rf /tmp/gh.tar.gz "/tmp/gh_${GH_VERSION}_linux_${ARCH}" \
 && gh --version

# just, from the release tarball (static musl build).
RUN read -r J_ARCH _ < /etc/leanix-arch \
 && ARCH="${TARGETARCH:-amd64}" && SUM_VAR="JUST_SHA256_${ARCH}" \
 && curl -fsSL -o /tmp/just.tar.gz \
      "https://github.com/casey/just/releases/download/${JUST_VERSION}/just-${JUST_VERSION}-${J_ARCH}-unknown-linux-musl.tar.gz" \
 && echo "${!SUM_VAR}  /tmp/just.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/just.tar.gz -C /usr/local/bin just \
 && rm /tmp/just.tar.gz \
 && just --version

# sshd for `ssh -p 2222 vscode@...` and WezTerm ssh_domains. It runs as the
# vscode user (no root needed, so it also starts under `docker run` with no
# extra privileges), accepts keys only, and gets per-container host keys at
# first start: none are baked into the image. `gh codespace ssh` starts its
# own sshd from the same openssh-server package.
COPY sshd/sshd_config /etc/leanix/sshd_config
COPY bin/leanix-entrypoint /usr/local/bin/leanix-entrypoint
RUN chmod 0755 /usr/local/bin/leanix-entrypoint \
 && rm -f /etc/ssh/ssh_host_*_key /etc/ssh/ssh_host_*_key.pub

COPY --from=scls /out/bin/simple-completion-language-server /usr/local/bin/
COPY bin/lean-dev /usr/local/bin/lean-dev
RUN chmod 0755 /usr/local/bin/lean-dev \
 && mkdir -p /opt/lean-prism && chown vscode:vscode /opt/lean-prism

# Docker ENV does not reach SSH logins (sshd builds the environment from
# /etc/profile), so put the toolchain on PATH for login shells as well.
# Without this, Helix over ssh/wezterm can't start lean-prism or lake.
RUN printf '%s\n' \
      'export ELAN_HOME=/home/vscode/.elan' \
      'export HELIX_RUNTIME=/opt/helix/runtime' \
      'case ":$PATH:" in *":/home/vscode/.elan/bin:"*) ;; *) export PATH="/opt/lean-prism/.lake/build/bin:/home/vscode/.elan/bin:$PATH" ;; esac' \
      > /etc/profile.d/leanix.sh \
 && echo '[ -r /etc/profile.d/leanix.sh ] && . /etc/profile.d/leanix.sh' >> /etc/zsh/zshenv \
 && chsh -s /usr/bin/zsh vscode

USER vscode
ENV ELAN_HOME=/home/vscode/.elan
ENV PATH=/opt/lean-prism/.lake/build/bin:/home/vscode/.elan/bin:${PATH}

# elan + the pinned toolchain. Projects pick their toolchain from
# lean-toolchain; this one is preinstalled so the first open is fast.
RUN curl -fsSL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh \
      | sh -s -- -y --no-modify-path --default-toolchain "leanprover/lean4:v${LEAN_VERSION}" \
 && lean --version

# lean-prism: `lean-prism serve` wraps `lake serve` and loads the plugin that
# streams goals/graphs to lean-tui. Building both targets puts the binary in
# .lake/build/bin and the plugin in .lake/build/lib, which is exactly the
# "plugin beside the binary" layout lean-prism looks in first, so nothing is
# built on first file open for LEAN_VERSION.
RUN git clone "${LEAN_PRISM_REPO}" /opt/lean-prism \
 && cd /opt/lean-prism && git checkout "${LEAN_PRISM_REV}" \
 && grep -q "v${LEAN_VERSION}" lean-toolchain \
      || { echo "lean-prism ${LEAN_PRISM_REV} does not target Lean ${LEAN_VERSION}: $(cat lean-toolchain)" >&2; exit 1; } \
 && lake build lean-prism lean-server-plugin \
 && test -f .lake/build/lib/liblean_x2dprism_LeanPrism_shared.so \
 && { lean-prism 2>&1 || true; } | grep -q 'Usage: lean-prism serve'

# Unicode abbreviation table (\to -> →, \N -> ℕ, ...) for scls, generated
# from the same file the VS Code extension uses.
COPY --chown=vscode:vscode gen-unicode-input.py /tmp/gen-unicode-input.py
RUN mkdir -p /home/vscode/.config/helix/unicode-input \
 && curl -fsSL -o /tmp/abbreviations.json \
      "https://raw.githubusercontent.com/leanprover/vscode-lean4/${VSCODE_LEAN4_REV}/lean4-unicode-input/src/abbreviations.json" \
 && python3 -I /tmp/gen-unicode-input.py /tmp/abbreviations.json /home/vscode/.config/helix/unicode-input/lean.toml \
 && simple-completion-language-server validate-unicode-input \
 && rm /tmp/abbreviations.json /tmp/gen-unicode-input.py

COPY --chown=vscode:vscode helix/config.toml helix/languages.toml /home/vscode/.config/helix/
COPY --chown=vscode:vscode wezterm/wezterm.lua /home/vscode/.config/wezterm/wezterm.lua
# zsh + oh-my-zsh (the base image ships oh-my-zsh for vscode), same theme and
# plugins as the host setup.
COPY --chown=vscode:vscode shell/zshrc /home/vscode/.zshrc
RUN test -d /home/vscode/.oh-my-zsh \
 && zsh -ic 'echo zsh ok; command -v lake lean-prism' > /dev/null

# Fail the build if Helix can't see the Lean grammar or the servers.
RUN hx --health lean | tee /tmp/hx-health \
 && grep -q 'lean-prism' /tmp/hx-health && grep -q 'scls' /tmp/hx-health \
 && grep 'Tree-sitter parser' /tmp/hx-health | grep -q '✓' \
 && rm /tmp/hx-health

# Same check as a fresh SSH login sees it (no Docker ENV).
RUN for sh in bash zsh; do \
      env -i HOME=/home/vscode USER=vscode TERM=dumb "$sh" -lc \
        'command -v lean lake lean-prism hx lean-tui simple-completion-language-server wezterm lazygit gh just && test -x /usr/sbin/sshd' \
      || exit 1; \
    done

EXPOSE 2222
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/leanix-entrypoint"]
CMD ["sleep", "infinity"]
