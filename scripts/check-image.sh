set -eu
cid=$(docker run -d --network none --read-only --user 1000:1000 --init \
  --security-opt no-new-privileges --shm-size 256m \
  --tmpfs /tmp:mode=1777,size=256m --tmpfs /app/data:uid=1000,gid=1000 \
  -e HOME=/tmp -e XDG_CACHE_HOME=/tmp/cache -e MUSE2API_DRIVER=browser \
  -e MUSE2API_NO_SANDBOX=1 -e MUSE2API_HEADLESS=true \
  -e MUSE2API_ACCOUNT_MAX_CONCURRENCY=1 -e MUSE2API_WARM_THREADS=0 "$1")
trap 'docker rm -f "$cid" >/dev/null' EXIT
for i in $(seq 1 45); do
  if docker exec "$cid" python -c '
import json, urllib.request
driver = json.load(urllib.request.urlopen("http://127.0.0.1:18610/readyz", timeout=2))["driver"]
assert driver["ok"] and driver["driver"] == "browser"
' 2>/dev/null; then
    echo "Chromium connected"
    exit 0
  fi
  [ "$(docker inspect -f '{{.State.Running}}' "$cid")" = true ] || break
  sleep 1
done
echo "Chromium did not connect" >&2
exit 1
