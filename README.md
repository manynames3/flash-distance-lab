# Flash Distance Lab

[Open the lab](https://flash-distance-lab.pages.dev) to see how moving a flash changes a portrait. Watch the meter, the highlights on the face and the brightness of the wall behind it.

## Try it in one minute

1. Choose a bare flash and set a reference exposure at 4 ft.
2. Move the flash to 8 ft without changing power. The subject loses two stops.
3. Add two stops of power, if you have the headroom. Compare the wall with the original exposure. It gets brighter relative to the subject because the extra distance to the wall now matters less.
4. Repeat with a large softbox up close. Look for the point where the meter starts to depart from the simple prediction below.

## Why the meter changes

For an ideal point source, the light reaching the subject follows the inverse-square law.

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

## Run locally

From the repository root, run `python3 -m http.server 8000` and open [localhost:8000](http://localhost:8000). No build step is required.

The page is one static `index.html`. `assets/subject-mask.png` is a cut-out mask of the subject used to expose her and the wall separately.

## Cloudflare Pages

The `flash-distance-lab` Pages project is a direct-upload project, so pushing to `main` does not deploy by itself. Deploy the repo root with:

```sh
npx wrangler pages deploy . --project-name flash-distance-lab --branch main
```
