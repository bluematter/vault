# engine

The system I use to research, write, and edit short-form video. Three pieces.

## 1. `prompt.md` — find proven angles

The prompt I paste into Claude to get video angles that actually travel, built for
your niche instead of generic. It interviews you first, then hands you 5 ready-to-film
angles with hooks, structure, and CTAs. Start here. [Open it.](prompt.md)

## 2. `rank-shortform.cjs` — find the real breakouts

Most people rank content by raw view count, which just tells you who has the biggest
account. This ranks by **outlier strength**: how hard a post beat *its own creator's*
normal numbers. A post that did 5x a creator's usual is evidence the topic or hook
broke out, independent of account size. That's the signal worth copying.

It reads a list of posts (`shortform-raw.json`), computes each creator's median as a
baseline, and surfaces the posts that beat their baseline by 2x or more and cleared a
real-views floor (so a 900-view fluke doesn't outrank a 3M-view breakout).

```bash
node rank-shortform.cjs
```

A sample `shortform-raw.json` is included so it runs out of the box. Swap in your own
data (handle, views, title per post) to rank your niche. Tune `VIEW_FLOOR` near the top
of the file for how big your creators are.

## 3. `assemble.sh` — edit the video in one command

Takes your raw clips and stitches a clean 1080x1920 vertical short. Per clip it trims
the dead air from tapping record/stop (without cutting your speech), normalizes the
frame, and the final render lands a clean keyframe at frame 0 so there's no black flash
at the start. Prefix a clip with `screen:` to crop the junk off a screen recording.

```bash
./assemble.sh -o out.mp4 hook.mp4 screen:demo.mp4 closer.mp4
```

Needs `ffmpeg`, `ffprobe`, and `python3`. Captions are not burned in here, do those
after if you want them.
