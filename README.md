# vnc-kiosk

One full-screen Chromium on a [TigerVNC](https://tigervnc.org) server, for showing a modern
web page on a device whose own browser is too old for it. It drives a Home Assistant
dashboard on a first-generation iPad mini (iOS 9).

```bash
docker run -d --name kiosk --hostname kiosk --shm-size 512m --restart unless-stopped \
  -p 5900:5900 -v ./profile:/profile \
  -e VNC_PASSWORD=change-me -e START_URL=http://homeassistant.local:8123/ \
  ghcr.io/richardvenneman/vnc-kiosk:latest
```

| Variable | Default | |
|---|---|---|
| `VNC_PASSWORD` | none, required | VNC uses the first 8 characters and does not encrypt the session: keep 5900 on a trusted network |
| `START_URL` | `about:blank` | the page to show |
| `VNC_RESOLUTION` | `1024x768` | use the device's own resolution, so nothing is scaled |
| `TZ` | UTC | |

`/profile` is the Chromium profile, with the page's login. It is made owned by uid 1000.

## Choices

- **TigerVNC's Xvnc instead of Xvfb plus x11vnc.** Xvnc is the X server and the VNC server
  in one, so it knows what changed and doesn't have to poll a second server for it.
- **Reduced motion.** Each animation frame is a screen update over VNC. Chromium asks pages
  for `prefers-reduced-motion`, which turns a fade into a single update.
- **No window manager, supervisor or terminal.** If Xvnc or Chromium exits, the container
  exits and the restart policy starts both again.
- **Runs as uid 1000** after fixing the profile's ownership. Chromium's own sandbox is off,
  because Docker's default seccomp profile blocks it: only show pages you trust.

The image is rebuilt every Sunday and on every push to `main`, and only published when the
smoke test (Chromium runs, VNC answers) passes.

Replaces [vnc-browser](https://github.com/richardvenneman/vnc-browser), a fork of a
general-purpose VNC browser image.
