#!/bin/zsh
# 사용: uninstall.sh <기능이름>   그 기능만 끈다(mod.json에 disabled 표시 → 원본으로 되돌린 뒤 나머지 기능 다시 적용)
#       uninstall.sh --all       모든 기능과 자동 재적용을 끈다
# 정본(스킬 폴더)의 mod.json도 함께 바꿔야 다른 Mac과 다음 설치에 반영된다. 이 스크립트는 정본을 고친다.
set -e
SRC=${0:A:h}; S=$HOME/.local/share/ai-native/eldo-custom; U=$(id -u); LA=$HOME/Library/LaunchAgents
if [[ "$1" == "--all" ]]; then
  for L in eldo-custom eldo-glow; do launchctl bootout gui/$U $LA/com.visionhub.$L.plist 2>/dev/null || true; mv -f $LA/com.visionhub.$L.plist $LA/com.visionhub.$L.plist.disabled 2>/dev/null || true; done
  for m in $S/mods/*/mod.json(N); do python3 -c "import json,sys;p=sys.argv[1];d=json.load(open(p));d['disabled']=True;json.dump(d,open(p,'w'),ensure_ascii=False,indent=1)" $m; done
else
  [[ -f $SRC/mods/$1/mod.json ]] || { echo "기능 없음: $1"; exit 1; }
  for m in $SRC/mods/$1/mod.json $S/mods/$1/mod.json; do python3 -c "import json,sys;p=sys.argv[1];d=json.load(open(p));d['disabled']=True;json.dump(d,open(p,'w'),ensure_ascii=False,indent=1)" $m; done
  [[ $1 == glow ]] && { launchctl bootout gui/$U $LA/com.visionhub.eldo-glow.plist 2>/dev/null || true; mv -f $LA/com.visionhub.eldo-glow.plist $LA/com.visionhub.eldo-glow.plist.disabled 2>/dev/null || true; }
fi
python3 $S/engine/apply.py --rebuild --quiet || true
$S/engine/reset-ext.sh --no-apply || echo "AI 작업이 끝난 뒤 $S/engine/reset-ext.sh --no-apply 를 실행하세요"
echo "완료"
