# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

Static site under `site/`, Vite and TypeScript with `@webgpu/types`, deployed to GitHub Pages (custom domain under khimani.dev later). Data comes from `site/data/`, which CI writes.

## Users

Two audiences, weighted equally:

- Blood developers choosing a shader for an app UI. They browse by category, tune sliders, and copy the two lines of Blood that load the shader.
- Newcomers arriving from a launch post or video. The first screen has to show what serum's shaders look like before anything else.

## Product Purpose

serum is a curated library of about 30 generative WGSL shaders for Blood's `pkg/shader`. The gallery shows every shader moving, lets visitors tune it live, and hands them the code to use it. Success: a developer goes from landing to pasted code in under a minute, and a newcomer understands what serum is from the first viewport.

## Positioning

Every shader is original, passes automatic gates (CPU and GPU agreement, loop seam, iteration budget), is graded, and is approved by the owner. Each one loads in two lines through the `serum` package. It is a curated set, not a dump.

## Operating Context

- Cards play pre-rendered loops (H.264 MP4, WebP fallback), so the page works without WebGPU.
- The live view runs the shader on WebGPU with sliders generated from the shader's `Params` annotations; slider values live in the URL, so a link reproduces a look.
- Without WebGPU, the live view shows the loop and says that sliders need WebGPU.

## Capabilities and Constraints

- Two tiers: 13 showpieces and 17 useful shaders (backgrounds, textures and noise, patterns, UI elements).
- Sections: front grid, live view, install and usage, about and contribute.
- Loops are 320x180 at 24 fps; cards must not upscale them past what still looks sharp.
- iOS limits concurrent inline video: cards play only while on screen.

## Brand Commitments

- Name: `serum`, lowercase.
- The gallery matches Blood's visual world (blood-lang.org): near-black ground, monospace text, red accent used as highlight stamps, condensed display wordmark, dithered imagery. serum is a library for Blood, not an official Blood or Anomaly product: it uses its own wordmark and does not reuse Blood's logo, drop mark or proprietary font builds. One exception, the owner's call on 2026-12-27: the v0.1.0 release video shows Blood's drop mark to say "for Blood", never beside or in place of serum's wordmark.

## Evidence on Hand

- Rendered stills and loop frames for each shader in `site/data/` (from CI).
- Shader metadata: name, about line, category, period, controls.
- No testimonials, users or benchmarks exist; none may be invented.

## Product Principles

1. The shaders are the content; chrome stays out of their way.
2. Every card moves, on every device.
3. From any shader to working code in one step.
4. Curation is visible: what passed, and why it was kept.
