#!/usr/bin/env bash
# Assemble a vertical (1080x1920) short from ordered clips.
# Per clip: trims the tap-record dead air (leading/trailing silence), normalizes to 1080x1920.
# Screen clips (prefix screen:) also get the bottom strip cropped to kill editor errors / monitor bezel.
# Final concat is re-encoded with a clean keyframe at frame 0 + faststart, so no black frames at the start.
# Captions are NOT added here (do those after, e.g. captions.py).
#
# Usage:
#   ./assemble.sh -o out.mp4 hook.mp4 screen:run.mp4 screen:moneybeat.mp4 brief_screen.mp4 ...
#   default treatment is "face" (no crop). Prefix a clip with screen: to crop its bottom junk.
# Requires: ffmpeg, ffprobe, python3.
set -uo pipefail

OUT="assembled.mp4"
if [ "${1:-}" = "-o" ]; then OUT="$2"; shift 2; fi
[ "$#" -ge 1 ] || { echo "usage: ./assemble.sh [-o out.mp4] [screen:|face:]clip1 clip2 ..." >&2; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
FIT="scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,fps=30,format=yuv420p"

i=0; : > "$TMP/list.txt"
for entry in "$@"; do
  i=$((i+1)); typ=face; f="$entry"
  case "$entry" in screen:*) typ=screen; f="${entry#screen:}";; face:*) f="${entry#face:}";; esac
  [ -f "$f" ] || { echo "missing: $f" >&2; exit 1; }
  # detect leading/trailing silence so we only trim the record/stop gaps, never speech
  read ss to < <(python3 - "$f" <<'PY'
import subprocess, re, sys
p = sys.argv[1]
dur = float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",p],
                           capture_output=True, text=True).stdout.strip())
e = subprocess.run(["ffmpeg","-nostdin","-i",p,"-af","silencedetect=noise=-30dB:d=0.18","-f","null","-"],
                   capture_output=True, text=True).stderr
s  = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", e)]
en = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", e)]
ss, to = 0.0, dur
if s and s[0] < 0.12 and en: ss = max(0.0, en[0] - 0.08)     # trim leading silence
if len(s) > len(en):         to = min(dur, s[-1] + 0.15)      # trim trailing silence (runs to EOF)
if to - ss < 0.4: ss, to = 0.0, dur                           # safety: never over-trim
print(f"{ss:.3f} {to:.3f}")
PY
)
  vf="$FIT"; [ "$typ" = screen ] && vf="crop=iw:ih*0.86:0:0,$FIT"
  ffmpeg -nostdin -y -ss "$ss" -to "$to" -i "$f" -vf "$vf" \
    -c:v libx264 -crf 19 -preset veryfast -c:a aac -b:a 192k -ar 44100 -ac 2 "$TMP/t_$i.mp4" 2>/dev/null
  echo "file '$TMP/t_$i.mp4'" >> "$TMP/list.txt"
  echo "  clip $i ($typ) trimmed [$ss .. $to]" >&2
done

# concat + clean re-encode: keyframe at frame 0, audio aligned to 0, faststart => no black start
ffmpeg -nostdin -y -f concat -safe 0 -i "$TMP/list.txt" \
  -c:v libx264 -crf 19 -preset veryfast -pix_fmt yuv420p -bf 0 -force_key_frames "expr:eq(n,0)" \
  -af "aresample=async=1:first_pts=0" -c:a aac -b:a 192k \
  -vsync cfr -muxpreload 0 -muxdelay 0 -avoid_negative_ts make_zero -fflags +genpts \
  -movflags +faststart "$OUT" 2>/dev/null

echo "done -> $OUT ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT")s)" >&2
