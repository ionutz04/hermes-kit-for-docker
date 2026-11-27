# hermes-kit image: Debian + Hermes Agent (Nous Research) + Claude Code + MCP runtimes.
#
# Build args (set them in docker/.env, the compose file forwards them):
#   KIT_UID / KIT_GID      uid/gid of the in-container user, match your host user so the
#                          bind-mounted repo stays writable from both sides (default 1000)
#   INSTALL_TAILSCALE      install the Tailscale CLI (the daemon runs in the optional sidecar)
#   TAILSCALE_VERSION      keep == the sidecar image tag (docker-compose.tailscale.yml)
#   INSTALL_HIMALAYA       install the Himalaya email CLI / MCP server
#   INSTALL_CLAUDE_CODE    install Claude Code (native installer)
ARG DEBIAN_VERSION=trixie
FROM debian:${DEBIAN_VERSION}

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# Base tools + runtimes the kit and typical MCP servers need:
#   python3 + ruamel.yaml  -> kit engine (tools/kitctl.py); Hermes keeps its own venv
#   nodejs/npm             -> `npx` MCP servers
#   uv                     -> `uvx` MCP servers (installed below)
#   jq, column (bsdextrautils) -> scripts and skills
RUN apt-get update && apt-get install -y --no-install-recommends \
        bash ca-certificates curl git sudo xz-utils procps less nano rsync \
        ripgrep build-essential tzdata gnupg \
        openssh-client jq iputils-ping dnsutils netcat-openbsd bsdextrautils \
        python3 python3-venv python3-pip python3-yaml python3-ruamel.yaml \
        nodejs npm \
    && rm -rf /var/lib/apt/lists/*

# uv / uvx (system-wide binaries)
RUN curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR=/usr/local/bin UV_NO_MODIFY_PATH=1 sh

# Optional: Tailscale CLI. Keep the version identical to the sidecar image.
ARG INSTALL_TAILSCALE=true
ARG TAILSCALE_VERSION=1.104.7
RUN if [ "$INSTALL_TAILSCALE" = "true" ]; then \
        . /etc/os-release \
        && curl -fsSL "https://pkgs.tailscale.com/stable/debian/${VERSION_CODENAME}.noarmor.gpg" \
            -o /usr/share/keyrings/tailscale-archive-keyring.gpg \
        && curl -fsSL "https://pkgs.tailscale.com/stable/debian/${VERSION_CODENAME}.tailscale-keyring.list" \
            -o /etc/apt/sources.list.d/tailscale.list \
        && apt-get update \
        && (apt-get install -y --no-install-recommends "tailscale=${TAILSCALE_VERSION}" \
            || { echo "WARNING: tailscale ${TAILSCALE_VERSION} not in repo, installing latest (keep sidecar in sync!)"; \
                 apt-get install -y --no-install-recommends tailscale; }) \
        && rm -rf /var/lib/apt/lists/*; \
    fi

# Non-root user (Claude Code refuses some modes as root). Passwordless sudo for apt installs.
ARG USERNAME=agent
ARG KIT_UID=1000
ARG KIT_GID=1000
RUN (getent group ${KIT_GID} >/dev/null || groupadd -g ${KIT_GID} ${USERNAME}) \
    && (id -u ${KIT_UID} >/dev/null 2>&1 && userdel -r "$(id -nu ${KIT_UID})" || true) \
    && useradd -m -s /bin/bash -u ${KIT_UID} -g ${KIT_GID} ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# ~/.kit is a volume holding tools installed by connectors at runtime (npm -g, uv tool,
# binaries) so they survive container re-creation without rebuilding the image.
ENV KIT_HOME="/home/${USERNAME}/.kit" \
    CLAUDE_CONFIG_DIR="/home/${USERNAME}/.claude"
ENV PATH="${KIT_HOME}/bin:${KIT_HOME}/npm/bin:/home/${USERNAME}/.local/bin:${PATH}" \
    NPM_CONFIG_PREFIX="${KIT_HOME}/npm" \
    npm_config_cache="${KIT_HOME}/cache/npm" \
    UV_TOOL_DIR="${KIT_HOME}/uv/tools" \
    UV_TOOL_BIN_DIR="${KIT_HOME}/bin" \
    UV_CACHE_DIR="${KIT_HOME}/cache/uv" \
    UV_PYTHON_INSTALL_DIR="${KIT_HOME}/uv/python"

# Pre-create dirs so named volumes get the right owner
RUN mkdir -p ~/.claude ~/.hermes ~/.kit/bin ~/workspace ~/.config/himalaya ~/.ssh && chmod 700 ~/.ssh

# Optional: Himalaya CLI (email; `himalaya mcp` is a stdio MCP server) -> ~/.local/bin/himalaya
ARG INSTALL_HIMALAYA=true
RUN if [ "$INSTALL_HIMALAYA" = "true" ]; then \
        curl -sSL https://raw.githubusercontent.com/pimalaya/himalaya/master/install.sh | PREFIX=~/.local sh; \
    fi

# Optional: Claude Code (native installer -> ~/.local/bin/claude)
ARG INSTALL_CLAUDE_CODE=true
RUN if [ "$INSTALL_CLAUDE_CODE" = "true" ]; then curl -fsSL https://claude.ai/install.sh | bash; fi

# Hermes Agent -> ~/.hermes/hermes-agent, command in ~/.local/bin/hermes.
# --non-interactive skips provider setup; run `./kit hermes setup` (or `./kit shell`) later.
RUN curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh \
        | bash -s -- --non-interactive --skip-browser --skip-computer-use

COPY --chown=${KIT_UID}:${KIT_GID} entrypoint.sh /usr/local/bin/kit-entrypoint
ENTRYPOINT ["/usr/local/bin/kit-entrypoint"]
CMD ["gateway"]
