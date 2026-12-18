# DockStop marketing site

A dependency-free, static site. Requires Node.js 20 or later; no install step,
API keys, backend, analytics, or third-party runtime requests.

```sh
cd site
npm run dev       # http://localhost:3000 (PORT may override)
npm run check     # JavaScript syntax, site links, and discovery metadata
npm run build     # static output in dist/
npm run preview   # serve the production output on port 3000
```

## Hosting

For a **separately approved** Vercel deployment, set the project Root Directory
to `site`. The included `vercel.json` selects the static build and supplies
security headers. Other static hosts can serve `site/dist` after `npm run build`.
The canonical URL, sitemap, and social metadata target `https://dockstop.app`;
this PR does not connect a project, publish, or modify DNS.

## Availability is intentional

- GitHub links point to `https://github.com/BandWithUs/dockstop`. The repository
  is currently private; visitors need repository access until a maintainer
  explicitly authorizes making it public. No public availability was created.
- Homebrew is **Coming soon**. The release branch contains only a tap scaffold,
  not a published package. Do not show a copyable install command until the
  tap owner, release artifact, checksum, and installation have been verified.
- Mac App Store is **Coming soon**, with no fabricated store URL or price.
  Replace the status only after sandbox feasibility and an actual listing.
- The monitor selector is an illustration, labeled as such, not a native app
  screenshot or evidence that Dock relocation prevention has been verified.
  The development notice keeps pending multi-display validation visible.

## Visual sources

The layout uses original code and artwork. Mobbin references were inspected
for restrained Mac-app presentation, clear hierarchy, and a single visual hero:

- [Sketch hero](https://mobbin.com/sites/sections/a8e27ceb-5766-47e1-922e-e320d5a95fa0)
- [Harvest for Mac hero](https://mobbin.com/sites/sections/acbf96de-3fd2-4719-b533-939d6dff0b2e)

No Mobbin screenshots, product artwork, or UI assets are redistributed.

`assets/wallpaper.webp` and its social crop were generated with Google's
**Nano Banana 3**, model `gemini-nano-banana-3`, through the Gemini Interactions
API. Art direction: an original panoramic coastal landscape of sage hills,
terracotta dunes, pale lavender mountains, warm ivory sky, and a still lake;
soft fine-art lighting, subtle grain, no text or interface. The generated
original is not needed at runtime. The SVG DockStop mark and device illustration
are original, editable vectors/CSS, not final native-app branding.

DM Sans is self-hosted, with its SIL Open Font License in
`assets/FONT-LICENSE.txt`. All page assets are served locally. Native details
elements work without JavaScript; only the illustrative display selector needs
JavaScript. Reduced-motion preferences are respected.
