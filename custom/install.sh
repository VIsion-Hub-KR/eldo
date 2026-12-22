#!/bin/zsh
# ELDO 사용자 기능 설치. 이 저장소를 받은 뒤 한 번 실행한다. 다시 실행하면 새 코드로 갱신한다.
# 사용: zsh custom/install.sh
# 1) 준비물을 확인한다. 2) 기능을 ~/.local/share/ai-native/eldo-custom/source/에 모은다.
# 3) core/install.sh가 기능별 설치와 자동 재적용(LaunchAgent)을 등록한다.
set -e
R=${0:A:h}; S=$HOME/.local/share/ai-native/eldo-custom; STAGE=$S/source
miss=()
[[ $(uname) == Darwin ]] || { echo "macOS에서만 설치할 수 있습니다."; exit 1; }
[[ -d $HOME/.connect-ai/connect-ai-browser/current ]] || miss+=("ELDO 앱(https://eldobrowser.com)을 설치하고 한 번 실행하세요")
for c in node npm python3 rsync; do command -v $c >/dev/null || miss+=("$c 명령이 필요합니다"); done
command -v swiftc >/dev/null || miss+=("swiftc가 필요합니다. 'xcode-select --install'을 실행하세요")
if (( ${#miss} )); then printf '설치 준비 부족:\n'; printf ' - %s\n' "${miss[@]}"; exit 1; fi
if [[ -f $S/source-path && "$(cat $S/source-path)" != "$STAGE" ]]; then
  echo "이미 다른 정본($(cat $S/source-path))에서 설치되어 있습니다. 덮어쓰지 않고 멈춥니다."; exit 1
fi
mkdir -p $STAGE/mods
rsync -a --delete --exclude node_modules --exclude __pycache__ $R/engine/ $STAGE/engine/
cp $R/core/install.sh $R/core/uninstall.sh $STAGE/
for m in $R/*/mod.json(N); do
  n=${m:h:t}; mkdir -p $STAGE/mods/$n
  rsync -a --delete --exclude '*.test.mjs' --exclude 'test_*.py' --exclude __pycache__ ${m:h}/ $STAGE/mods/$n/
done
for d in $STAGE/mods/*(N/); do [[ -f $R/${d:t}/mod.json ]] || rm -rf $d; done
zsh $STAGE/install.sh
echo "ELDO 작업이 모두 끝나면 자동으로 ELDO를 다시 시작해 기능을 적용합니다. 확인: zsh $S/engine/verify.sh --static"
