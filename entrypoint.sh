#!/bin/bash
# Starts Xvnc and Chromium. When either one exits, so does the container, and Docker's
# restart policy starts both again from a clean state.
set -euo pipefail

if [ "$(id -u)" = 0 ]; then
    # The profile is a bind mount that may come from an older, root-owned kiosk.
    chown -R kiosk:kiosk /profile
    mkdir -p /tmp/.X11-unix
    chmod 1777 /tmp/.X11-unix
    exec setpriv --reuid=kiosk --regid=kiosk --init-groups \
        env HOME=/home/kiosk USER=kiosk "$0" "$@"
fi

: "${VNC_PASSWORD:?set VNC_PASSWORD (VNC uses the first 8 characters)}"
if ! [[ "$VNC_RESOLUTION" =~ ^[0-9]+x[0-9]+$ ]]; then
    echo "VNC_RESOLUTION must look like 1024x768" >&2
    exit 1
fi

printf '%s\n' "$VNC_PASSWORD" | vncpasswd -f > "$HOME/.vncpasswd"
chmod 600 "$HOME/.vncpasswd"
unset VNC_PASSWORD

# Left behind when the previous container was killed. Only this container uses the
# profile and the display, so the locks are always stale here.
rm -f /profile/Singleton* /tmp/.X0-lock /tmp/.X11-unix/X0

# X itself listens on a local socket only; VNC on 5900 is the one way in.
Xvnc :0 \
    -geometry "$VNC_RESOLUTION" -depth 24 \
    -rfbport 5900 -SecurityTypes VncAuth -PasswordFile "$HOME/.vncpasswd" \
    -AlwaysShared -AcceptSetDesktopSize=0 -FrameRate 60 \
    -nolisten tcp -s 0 -dpms -Log "*:stderr:10" &
xvnc=$!

for _ in {1..50}; do
    [ -S /tmp/.X11-unix/X0 ] && break
    kill -0 "$xvnc"
    sleep 0.1
done

# Without a window manager, Chromium makes a window that equals the screen one pixel
# smaller, which leaves a black line on the right and at the bottom. Ask for one more.
window="$((${VNC_RESOLUTION%x*} + 1)),$((${VNC_RESOLUTION#*x} + 1))"

# Every animation frame is a screen update over VNC, so ask pages for reduced motion.
# There is no GPU: --disable-gpu draws in software directly instead of emulating one.
# --no-sandbox because Docker's default seccomp profile blocks Chromium's sandbox.
DISPLAY=:0 chromium \
    --kiosk --window-position=0,0 --window-size="$window" \
    --user-data-dir=/profile --password-store=basic \
    --no-sandbox --test-type --disable-dev-shm-usage --disable-gpu \
    --force-prefers-reduced-motion --disable-smooth-scrolling \
    --disable-pinch --overscroll-history-navigation=0 \
    --no-first-run --noerrdialogs --disable-session-crashed-bubble \
    "$START_URL" &

wait -n
echo "Xvnc or Chromium exited, stopping the container" >&2
exit 1
