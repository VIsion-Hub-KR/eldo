#!/bin/zsh
# 모든 내 기능 점검. 엔진(수정이 모두 들어가 있는지) + 각 기능의 verify.sh. JSON 한 줄 출력, 실패면 exit 1.
# 사용: verify.sh [--static]   --static은 실제 AI 작업을 열지 않는다
S=$HOME/.local/share/ai-native/eldo-custom
fail=()
out=$(python3 $S/engine/apply.py --quiet 2>&1); [[ $? -eq 0 ]] || fail+=(engine)
echo "$out" | grep -q ' patched$' && fail+=(engine-was-missing-patches)
launchctl print gui/$(id -u)/com.visionhub.eldo-custom >/dev/null 2>&1 || fail+=(auto-agent)
node $HOME/.connect-ai/connect-ai-browser/current/bin/cab.mjs status >/dev/null 2>&1 || fail+=(eldo-not-running)
for v in $S/mods/*/verify.sh(N); do
  m=${v:h:t}; grep -q '"disabled": *true' ${v:h}/mod.json && continue
  zsh $v "$@" >&2 || fail+=($m)
done
python3 -c "import json,sys;f=sys.argv[1].split();print(json.dumps({'ok':not f,'fail':f}))" "${fail[*]}"
[[ ${#fail[@]} -eq 0 ]]
