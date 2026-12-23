#!/bin/sh
# FENIX_CAMPUSH_20261223 (VIKI, Jeff: full-motion compressed video, one stream per printer to the hub).
# The chamber camera encodes H.264 itself; ffmpeg only copies it (no re-encode, ~5-10% CPU) and pushes ONE
# RTSP stream to the hub go2rtc, which fans it out to every browser (WebRTC/MSE) and makes snapshots there.
. /etc/fenix-campush.env
DEV=""
for d in /dev/v4l/by-path/*-video-index0; do
  v4l2-ctl -d "$d" --list-formats 2>/dev/null | grep -q H264 && { DEV="$d"; break; }
done
[ -n "$DEV" ] || { echo "fenix-campush: no H.264 camera found"; exit 1; }
exec ffmpeg -hide_banner -loglevel error -nostdin \
  -f v4l2 -input_format h264 -video_size "${CAM_SIZE:-1280x720}" -framerate "${CAM_FPS:-30}" \
  -use_wallclock_as_timestamps 1 -i "$DEV" \
  -c:v copy -an -f rtsp -rtsp_transport tcp \
  "rtsp://${HUB_USER}:${HUB_PASS}@${HUB_HOST:-192.168.1.201}:8554/${CAM_ID}"
