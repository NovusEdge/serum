# Gallery research (as of 2026-12-26)

## Q1: loop encoding for the grid cards

Recommendation: H.264 MP4 (yuv420p, faststart, keyframe at loop start, last frame wrapping to first) for every card. Fallback: animated WebP for browsers that refuse the MP4 (none expected), or a PNG sprite sheet drawn to canvas if autoplay is blocked.

Evidence:
- WebKit bug 326979, filed 2026-10-09, fixed 2026-10-27: on Safari 27 / iOS 27.0.1, a muted autoplaying looping WebM (VP8/VP9) stops at the second loop boundary. The same content as H.264 MP4 loops indefinitely. Not reproducible on iOS 26.6.2 (iPhone 16 Pro Max). https://bugs.webkit.org/show_bug.cgi?id=326979
- Safari WebM/VP9 with transparency is unsupported; HEVC alpha is the usual Apple route (2024 article, inferred for iOS 26, not confirmed). https://jakearchibald.com/2024/video-with-transparency/ (secondary sources only; see gaps)
- AV1 on Safari: caniuse (Nov 2026 usage data) lists Safari iOS as "partial" for 17.0 to 27.3, not supported before 16.7. Hardware-only decoding per Bitmovin. https://caniuse.com/av1 , https://bitmovin.com/blog/apple-av1-support/
- Animated WebP: caniuse (Nov 2026 usage) lists Safari iOS supported from 14 through 27.3. Animation is not broken out on that page. https://caniuse.com/webp
- Animated AVIF: Safari support since 16/17 per sources that disagree; black-background and slow-decode bugs reported on Apple forums and WebKit bug 305155 (Jan 2026). Rejected for the cards: tooling is rough and the bugs are live. https://developer.apple.com/forums/thread/794196 , https://bugs.webkit.org/show_bug.cgi?id=305155
- Simultaneous inline video on iOS: no documented numeric decoder cap found. Apple's developer discussion on the historic one-video-at-a-time restriction says it still applies in 2025 and causes playback interruptions. Muted, playsinline, same-origin MP4 cards are the least-restricted case. https://lists.webkit.org/pipermail/webkit-dev/2025-May/032756.html . Android Chromium: no fixed per-page cap found; the OEM codec list is the effective ceiling. Unverified for 40 cards; test on a real device.
- Sprite sheet via canvas: no decoder limits, no autoplay policy issue once the canvas is driven by a timer, but it is the most code (about 40 cards x 192 frames of PNG decode) and loads 10x the bytes of a video. Use only as the no-autoplay fallback.

Banding: 8-bit H.264 can band on smooth gradients. Mitigation: CRF about 18 to 20, add grain or dither in the shader. Not sourced here; check on the actual shaders.

Seamless loop: the `loop` attribute can leave a gap on some browsers. Encode the last frame equal to the first and test on iOS. Not sourced here.

Encoding in CI: ffmpeg with libx264 (ubuntu-latest package), `-pix_fmt yuv420p -movflags +faststart -crf 18`. Not sourced here.

## Q2: build tooling

Recommendation: Vite 8.1 (dev server, static build, one dependency, plus @webgpu/types in tsconfig). Lazier option: plain tsc to dist/ and any static file server, since the site is a few ES modules.

Evidence:
- Vite 8 stable announced 2026-03-12: Rolldown replaces esbuild+Rollup, Node 20.19+ / 22.12+. https://vite.dev/blog/announcing-vite8.html (via search)
- Vite 8.1 dated 2026-06-23: experimental bundled dev mode, Wasm ESM imports, Lightning CSS progress. https://vite.dev/blog/announcing-vite8-1
- esbuild latest seen: 0.28.2 (Debian tracker, 2026-08-09). Changelog not read. https://github.com/evanw/esbuild/releases
- Bun bundler: `bun build` writes bundles, type checking is opt-in (`--check`), and no static dev server is documented on the page read. https://bun.com/docs/bundler
- @webgpu/types: latest seen 0.1.70 (depscope, package updated 2026-05-11). Not confirmed against the registry. Check with `npm view @webgpu/types version`. https://depscope.dev/pkg/npm/@webgpu/types

Rejected, one line each:
- esbuild: fast, but no HTML dev server or type checking; you would own the glue Vite already gives.
- Bun bundler: no confirmed dev server, type checking opt-in, and the runtime is an extra toolchain to own.
- Plain tsc: the lazy option that works for a few modules, but no dev server with reload.

## Gaps
- No primary Apple source for AV1/VP9-alpha on iOS 26 or 27.
- No numeric decoder cap for iOS or Android found.
- Banding and loop-gap claims are not sourced; test them.
- Vite 8 requires Node 20.19+ or 22.12+ (search summary, not fetched from vite.dev).
