FROM debian:trixie-slim
ENV DEBIAN_FRONTEND=noninteractive
COPY archflow.deb /tmp/archflow.deb
# Standard OS graphics/test tools only. No node, npm, Codex, Chromium, or dev environment.
RUN apt-get update && apt-get install -y --no-install-recommends xvfb xauth curl xdotool dbus-x11 ca-certificates fonts-dejavu-core libgl1-mesa-dri && apt-get install -y --no-install-recommends /tmp/archflow.deb && useradd -m -s /bin/bash archflowqa && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp
