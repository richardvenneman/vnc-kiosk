#!/bin/bash
# Healthy when the VNC server greets a client and Chromium is running. An open port alone
# proves nothing: x11vnc once accepted connections and then hung.
exec 3<>/dev/tcp/127.0.0.1/5900 || exit 1
read -r -n 3 -t 3 banner <&3 || exit 1
[ "$banner" = RFB ] || exit 1
for comm in /proc/[0-9]*/comm; do
    read -r name < "$comm" 2>/dev/null || continue
    [ "$name" = chromium ] && exit 0
done
exit 1
