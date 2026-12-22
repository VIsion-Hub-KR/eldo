#!/bin/zsh
# ELDO 내 기능 설치·갱신. 스킬 폴더(NAS 정본)의 engine/·mods/를 ~/.local/share/ai-native/eldo-custom/에 복사하고,
# 각 기능의 install.sh를 실행하고, 자동 재적용 LaunchAgent(com.visionhub.eldo-custom)를 등록한다.
# 사용: install.sh [--mark-loaded]   (지금 ELDO가 이미 수정된 확장 코드를 읽고 있을 때)
set -e
SRC=${0:A:h}; S=$HOME/.local/share/ai-native/eldo-custom; U=$(id -u); LA=$HOME/Library/LaunchAgents
mkdir -p $S/engine/tools $S/mods
rsync -a --delete --exclude node_modules $SRC/engine/ $S/engine/
rsync -a --delete $SRC/mods/ $S/mods/
chmod +x $S/engine/*.sh $S/engine/*.py $S/mods/*/*.sh(N)
[[ -d $S/engine/tools/node_modules/classic-level ]] || (cd $S/engine/tools && npm install --no-audit --no-fund --silent)
# 예전 eldo-glow 단독 설치본 정리(설정·백업은 남긴다)
OLD=$HOME/.local/share/ai-native/eldo-frame-patch
if [[ -f $LA/com.visionhub.eldo-frame-patch.plist ]]; then
  launchctl bootout gui/$U $LA/com.visionhub.eldo-frame-patch.plist 2>/dev/null || true
  mv -f $LA/com.visionhub.eldo-frame-patch.plist $LA/com.visionhub.eldo-frame-patch.plist.disabled
fi
[[ -f $OLD/loaded-version && ! -f $S/loaded-version ]] && cp $OLD/loaded-version $S/loaded-version
echo "$SRC" > $S/source-path   # auto.sh가 이 정본에서 기능 변경을 받아 온다
python3 $S/engine/sync.py --stamp-only
python3 $S/engine/apply.py --snapshot
for i in $S/mods/*/install.sh(N); do grep -q '"disabled": *true' ${i:h}/mod.json || zsh $i; done
[[ "$1" == "--mark-loaded" ]] && python3 -c "import json;print(json.load(open('$HOME/.connect-ai/browser/bridge-ext/manifest.json'))['version'])" > $S/loaded-version
cat > $LA/com.visionhub.eldo-custom.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.visionhub.eldo-custom</string>
<key>ProgramArguments</key><array><string>/bin/zsh</string><string>$S/engine/auto.sh</string></array>
<key>EnvironmentVariables</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
<key>WatchPaths</key><array><string>$SRC/mods</string><string>$SRC/engine</string><string>$HOME/.connect-ai/connect-ai-browser</string><string>$HOME/.connect-ai/browser/bridge-ext</string><string>$HOME/.connect-ai/browser/theme-ext</string><string>$HOME/.connect-ai/browser/search-ext</string></array>
<key>StartInterval</key><integer>3600</integer>
<key>RunAtLoad</key><true/>
<key>StandardOutPath</key><string>$S/auto.log</string><key>StandardErrorPath</key><string>$S/auto.log</string>
</dict></plist>
PL
plutil -lint $LA/com.visionhub.eldo-custom.plist >/dev/null
launchctl bootout gui/$U $LA/com.visionhub.eldo-custom.plist 2>/dev/null || true
launchctl bootstrap gui/$U $LA/com.visionhub.eldo-custom.plist
echo "설치 완료. 기능: $(ls $S/mods | tr '\n' ' ')· 확장 읽힘 버전: $(cat $S/loaded-version 2>/dev/null || echo '다시 읽기 대기')"
