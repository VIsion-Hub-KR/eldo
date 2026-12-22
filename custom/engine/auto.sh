#!/bin/zsh
# LaunchAgent com.visionhub.eldo-custom가 ELDO 파일·NAS 정본(스킬 폴더)이 바뀔 때와 1시간마다 실행한다.
# 0) NAS 정본의 기능 변경(다른 Mac에서 추가·수정·끄기)을 받아 오고, 바뀐 기능의 install.sh를 실행한다.
# 1) 새 ELDO 버전이면 원본 사본을 만든다. 2) 모든 내 기능을 적용한다.
# 3) 확장 코드가 바뀌었거나 bridge 버전이 바뀌면, AI 작업이 없을 때 ELDO를 다시 시작하고 점검한다.
# 4) 등록 안 된 수정(drift)을 찾아 알린다. 결과는 알림과 auto.log에 남긴다.
S=$HOME/.local/share/ai-native/eldo-custom
LOG=$S/auto.log; LOCK=$S/auto.lock
note() { osascript -e "display notification \"$1\" with title \"ELDO 내 기능\"" >/dev/null 2>&1; echo "$(date '+%F %T') $1" >> $LOG; }
if [[ -f $LOCK ]] && kill -0 $(cat $LOCK) 2>/dev/null; then exit 0; fi
echo $$ > $LOCK; trap 'rm -f $LOCK' EXIT
sleep 5   # 설치기·동기화가 파일 복사를 끝낼 시간
python3 $S/engine/sync.py >> $LOG 2>&1 && S_CHANGED=1
python3 $S/engine/apply.py --snapshot >> $LOG 2>&1
out=$(python3 $S/engine/apply.py 2>&1); rc=$?; echo "$out" | grep -v ' already$' >> $LOG
[[ $rc -eq 0 ]] || { note "새 버전에서 내 기능 수정 자리를 못 찾았습니다. AI에게 'ELDO 내 기능 다시 맞춰 줘'라고 말씀해 주세요."; exit 1; }
reloads=$(echo "$out" | sed -n 's/^RELOADS //p')
cur=$(python3 -c "import json;print(json.load(open('$HOME/.connect-ai/browser/bridge-ext/manifest.json'))['version'])" 2>/dev/null)
mode=$(cat "$S/reload-pending" 2>/dev/null)
[[ -z "$mode" && "$reloads" == *restart* ]] && mode=restart
[[ "$cur" != "$(cat $S/loaded-version 2>/dev/null)" || "$reloads" == *ext-sw* ]] && mode=ext
if [[ -n "$mode" ]]; then
  print -r -- "$mode" > "$S/reload-pending"
  echo "$(date '+%F %T') 다시 읽기 필요($mode, bridge $cur), AI 작업이 끝나기를 기다립니다" >> $LOG
  done=0
  for i in {1..720}; do   # 최대 12시간
    if node "$S/engine/idle.mjs" >> "$LOG" 2>&1; then
      reset_args=(--no-apply)
      [[ $mode == restart ]] && reset_args+=(--restart-only)
      "$S/engine/reset-ext.sh" "${reset_args[@]}" >> "$LOG" 2>&1
      reset_rc=$?
      [[ $reset_rc -eq 2 ]] && { sleep 60; continue; }
      [[ $reset_rc -ne 0 ]] && { note "ELDO $cur 다시 시작 실패. 다음 실행에서 다시 시도합니다."; done=2; break; }
      sleep 6; r=$($S/engine/verify.sh 2>>$LOG); vrc=$?
      [[ $vrc -ne 0 ]] && { sleep 20; r=$($S/engine/verify.sh 2>>$LOG); vrc=$?; }   # 켜진 직후 한 번 실패할 수 있어 한 번 더
      echo "$r" >> $LOG
      if [[ $vrc -eq 0 ]]; then echo "$cur" > $S/loaded-version; rm -f "$S/reload-pending"; note "ELDO $cur에 내 기능을 모두 다시 적용하고 확인했습니다."; done=1
      else note "ELDO $cur 내 기능 확인 실패. AI에게 'ELDO 내 기능 다시 맞춰 줘'라고 말씀해 주세요."; done=2; fi
      break
    fi
    sleep 60
  done
  [[ $done -eq 0 ]] && note "ELDO $cur: 12시간 동안 AI 작업이 끝나지 않아 다시 적용을 미뤘습니다."
fi
python3 $S/engine/apply.py --drift >> $LOG 2>&1
exit 0
