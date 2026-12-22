#!/bin/zsh
# glow 점검: 금빛 프로그램·LaunchAgent, 그리고(--static이 아니면) 실제 AI 작업 중 창 위치 기록과 금빛 창.
S=$HOME/.local/share/ai-native/eldo-custom; B=$HOME/.connect-ai/browser; D=${0:A:h}
ok=0
pgrep -f "$S/bin/eldo-glow" >/dev/null || { echo "glow: 프로그램이 실행 중이 아님"; ok=1; }
launchctl print gui/$(id -u)/com.visionhub.eldo-glow >/dev/null 2>&1 || { echo "glow: LaunchAgent 없음"; ok=1; }
[[ "$1" == "--static" || $ok -ne 0 ]] && exit $ok
start=$(($(date +%s)*1000)); out=$(mktemp)
node $HOME/.connect-ai/connect-ai-browser/current/bin/cab.mjs nodejs -f $D/verify.mjs >$out 2>&1 &
pid=$!
for attempt in {1..80}; do
  grep -q '^SPACE ' "$out" && break
  kill -0 $pid 2>/dev/null || break
  sleep 0.25
done
sleep 2
glow=$(cat "$B/vh-glow/_status.json" 2>/dev/null)
wait $pid || { cat "$out"; rm -f "$out"; exit 1; }
sid=$(grep -o 'SPACE [0-9]*' $out | awk '{print $2}'); pos=$(cat $B/vh-glow/$sid.json 2>/dev/null); rm -f $out
python3 - "$pos" "$glow" "$start" "$sid" <<'PY'
import json,sys
pos=json.loads(sys.argv[1] or "{}"); glow=json.loads(sys.argv[2] or "{}"); start=int(sys.argv[3])
ok_pos = pos.get("ts",0) >= start and pos.get("w",0) > 0 and pos.get("v") is not False
ok_glow = glow.get("ts",0) >= start and any(str(g.get("space")) == sys.argv[4] and g.get("state")=="work" for g in glow.get("glows",[]))
print("glow: 창 위치", "ok" if ok_pos else "FAIL", pos)
print("glow: 금빛 창", "ok" if ok_glow else "FAIL", glow)
sys.exit(0 if ok_pos and ok_glow else 1)
PY
