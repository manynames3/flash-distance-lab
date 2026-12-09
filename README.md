# Flash Distance Lab

Flash Distance Lab is an interactive education site for learning how flash exposure changes as the light moves closer to or farther from a portrait subject.

Live site: [https://flash-distance-lab.pages.dev](https://flash-distance-lab.pages.dev)

The simulator is built around the inverse-square law:

```text
subject light = flash power / distance^2
```

That means distance changes are dramatic. Moving a flash from 4 ft to 8 ft does not make the light half as strong; it makes the subject receive one quarter as much light, or two stops less exposure. To hold the same exposure after doubling distance, flash power has to increase by four times.

## What it teaches

- How flash-to-subject distance changes exposure, shown on the photo pixel by pixel
- Why doubling distance costs two stops, read on a handheld-meter style display (f/8 +0.3)
- How power in third stops compensates for a distance change, from a reference you choose
- How the wall behind the subject falls off as the light moves (dark backgrounds vs even light)
- Why softboxes trade light for softness, and why big boxes up close bend the inverse-square rule
- Where highlights clip, with camera-style stripes on the subject only

The page is one static `index.html`. `assets/subject-mask.png` is a cut-out mask of the subject used to expose her and the wall separately.

## Cloudflare Pages

Use Cloudflare Pages Git integration with these settings:

- Production branch: `main`
- Framework preset: `None`
- Build command: `exit 0`
- Build output directory: `.`

Cloudflare Pages will deploy the static files from the repository root and rebuild automatically on pushes to `main`.
