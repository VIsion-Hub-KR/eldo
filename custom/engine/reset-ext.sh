#!/bin/zsh
# ELDO를 다시 시작해 수정한 bridge 확장 코드를 새로 읽힌다.
# 같은 버전이면 Chrome이 예전 서비스 워커 코드를 계속 쓴다. 그래서 이 확장의 등록 기록(REG·REGID_TO_ORIGIN)만 지운다.
# 사이트 서비스 워커는 건드리지 않는다. 지우기 전 Database를 backup/에 복사한다(최근 5개 유지).
# 사용: reset-ext.sh [--force] [--restart-only] [--no-apply]
set -e
S=$HOME/.local/share/ai-native/eldo-custom
# SSH에서 ELDO를 띄우면 키체인(Chromium Safe Storage)을 못 열어 쿠키를 풀지 못하고 지운다 = 모든 사이트 로그아웃.
# 2026-12-20 Mac mini에서 실제로 쿠키가 0개가 됐다. SSH 안에서는 화면 세션(gui 도메인) 일회성 LaunchAgent로 다시 실행한다.
if [[ -n "$SSH_CONNECTION$SSH_TTY" && -z "$VH_GUI" ]]; then
  U=$(id -u); L=com.visionhub.eldo-reset; P=/tmp/$L.plist; O=/tmp/$L.log; : > $O
  args=""; for a in "$@"; do args+="<string>$a</string>"; done
  cat > $P <<PL
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict>
<key>Label</key><string>$L</string><key>ProgramArguments</key><array><string>/bin/zsh</string><string>-l</string><string>$0</string>$args</array>
<key>EnvironmentVariables</key><dict><key>VH_GUI</key><string>1</string></dict><key>RunAtLoad</key><true/>
<key>StandardOutPath</key><string>$O</string><key>StandardErrorPath</key><string>$O</string></dict></plist>
PL
  launchctl bootout gui/$U/$L 2>/dev/null || true; launchctl bootstrap gui/$U $P
  for i in {1..150}; do grep -qE "다시 시작 완료|확인 실패|멈춥니다" $O 2>/dev/null && break; sleep 1; done
  cat $O; launchctl bootout gui/$U/$L 2>/dev/null || true; grep -q "다시 시작 완료" $O
  exit $?
fi
CAB=(node $HOME/.connect-ai/connect-ai-browser/current/bin/cab.mjs)
if [[ " $* " != *" --force "* ]] && ! node "$S/engine/idle.mjs"; then echo "열린 AI 작업 공간이 있어 멈춥니다."; exit 2; fi
APP=$(python3 -c "import json;print(json.load(open('$HOME/.connect-ai/browser/run.json')).get('cabBin',''))" 2>/dev/null || true)
$CAB stop >/dev/null 2>&1 || true; sleep 3
[[ " $* " == *" --no-apply "* ]] || python3 $S/engine/apply.py --quiet >/dev/null || true
DB="$HOME/.connect-ai/browser/profile/Default/Service Worker/Database"
if [[ " $* " != *" --restart-only "* && -d "$DB" ]]; then
  mkdir -p $S/backup; cp -R "$DB" "$S/backup/sw-database-$(date +%Y%m%d-%H%M%S)"
  python3 $S/engine/prune_backups.py $S/backup 5
  (cd $S/engine/tools && node del.mjs "$DB" "$(cat $HOME/.connect-ai/browser/.bridge-ext-id)")
fi
if [[ "$APP" == /Applications/* && -d /Applications/ELDO.app ]]; then open -g -a /Applications/ELDO.app
else nohup $CAB start >/dev/null 2>&1 &; fi
for i in {1..90}; do
  if $CAB doctor 2>&1 | grep -q 'Bridge extension connected' && $CAB status >/dev/null 2>&1; then sleep 5; echo "ELDO 다시 시작 완료"; exit 0; fi
  sleep 1
done
echo "ELDO 연결 확인 실패"; exit 1
