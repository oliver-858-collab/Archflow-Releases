#!/bin/bash
# Run only inside clean Debian with separate, empty user directory and no internet.
set -euo pipefail
printf 'Clean OS: '; . /etc/os-release; echo "$PRETTY_NAME"
for cmd in node npm npx codex chromium google-chrome; do
  if command -v "$cmd" >/dev/null; then echo "Unexpected system dependency: $cmd"; exit 1; fi
done
test "$(dpkg-query -W -f='${Version}' archflow-offline-preview)" = 1.5.0
test -x /usr/bin/archflow-desktop
test -x /usr/bin/archflow-node
test -x /usr/bin/archflow-mcp
test -x /opt/Archflow/resources/node/bin/node
test -f /opt/Archflow/resources/node/LICENSE
test "$(archflow-node --version)" = 'v22.24.0'
test "$(readlink -f /usr/bin/archflow-desktop)" = /opt/Archflow/archflow-desktop
grep -F 'Exec=/opt/Archflow/archflow %U' /usr/share/applications/archflow.desktop
# The old development cache does not exist.
test ! -e "$HOME/.cache/codex-runtimes"
test "$(readlink -f /usr/bin/archflow)" = /opt/Archflow/archflow
ldd /opt/Archflow/archflow | tee /tmp/archflow-ldd.log
! grep -q 'not found' /tmp/archflow-ldd.log
mkdir -p "$HOME/empty project folder" "$HOME/qa"
cd "$HOME/empty project folder"
# A user-normal launch (not a developer or Playwright command). The X server
# comes from the test harness rather than the product. Keep its startup-only
# profile separate: terminating this preliminary process must not simulate a crash
# in the subsequent full workflow profile, which tests its own real restart.
normal_home="$HOME/normal-launch-profile"
mkdir -p "$normal_home"
HOME="$normal_home" XDG_CONFIG_HOME="$normal_home/.config" XDG_CACHE_HOME="$normal_home/.cache" XDG_DATA_HOME="$normal_home/.local/share" archflow-desktop >/tmp/archflow-launch.log 2>&1 &
pid=$!
cleanup(){ kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; }
trap cleanup EXIT
ready=false
for _ in $(seq 1 60); do
  if ! kill -0 "$pid" 2>/dev/null; then cat /tmp/archflow-launch.log; exit 1; fi
  if curl -fsS --max-time 1 http://127.0.0.1:5198/index.html >/tmp/archflow-index.html && grep -qi '<title>Archflow' /tmp/archflow-index.html && xdotool search --onlyvisible --name 'Archflow' >/tmp/archflow-windows; then ready=true; break; fi
  sleep 1
done
if [[ "$ready" != true ]]; then cat /tmp/archflow-launch.log; echo 'Normal installed launcher did not produce a visible window'; exit 1; fi
echo 'PASS normal installed command and window from empty folder and no developer PATH'
cleanup; trap - EXIT
# The previous normal launch must stop. Use a different, fresh profile for the
# entire modelling and restart sequence without changing application preferences.
export XDG_CONFIG_HOME="$HOME/full-qa-config" XDG_CACHE_HOME="$HOME/full-qa-cache" XDG_DATA_HOME="$HOME/full-qa-data"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
for _ in $(seq 1 20); do
 if ! curl -fsS --max-time 1 http://127.0.0.1:5198/ >/dev/null 2>&1; then break; fi
 sleep 1
done
# No system Node: test runner itself and optional bridge use the installed runtime.
ARCHFLOW_EXECUTABLE=/usr/bin/archflow-desktop \
ARCHFLOW_NODE=/usr/bin/archflow-node \
ARCHFLOW_MCP=/usr/bin/archflow-mcp \
ARCHFLOW_QA_DIR="$HOME/qa" \
archflow-node /qa/smoke.mjs
echo 'PASS clean Debian offline install and full desktop workflow'


# Native Save and Save As use the actual system picker in smoke.mjs.

# Real GUI QA waits for the GTK location field before typing.

# Electron 45 origin-scoped native file checks may omit WebContents.

# Close the project-controls dialog before exercising the actual Ctrl+S shortcut.

# Project controls is a split view: focus the Plan pane for the Ctrl+S shortcut.

# Verify reopened file through persisted native recent-project handle after restart.
