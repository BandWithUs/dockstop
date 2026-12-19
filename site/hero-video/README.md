# The multi-screen shuffle

A silent, 12-second homepage hero candidate. An illustrated MacBook and Studio Display reuse the site's wallpaper, palette, and DM Sans type. The pointer dips toward Send and Add task, the Dock hops between screens and covers the controls, and one last pass shows the same action with DockStop enabled.

- `hero.mp4` — H.264, fast start
- `hero.webm` — VP9
- `hero-poster.webp` — still of the Dock blocking Send

The two videos are 1600 × 800 at 24 fps. This is an illustration, not macOS footage. The candidate is not wired into the live homepage or included in the site build.

## Preview and render

Open `scene.html` directly in Chrome for an animated preview. It shows a still instead when reduced motion is enabled.

To rebuild the deliverables, run `node site/hero-video/render.mjs` from the repository root using Node.js 20+, Google Chrome, and FFmpeg with H.264, VP9, and WebP encoding support. Set `CHROME_BIN` if the executable is not on the PATH as `google-chrome`. The renderer samples the canvas at fixed timestamps and writes the three files here.
