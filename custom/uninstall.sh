#!/bin/zsh
# ELDO 사용자 기능 끄기.
# 사용: zsh custom/uninstall.sh <기능이름>   그 기능만 끈다. 다시 켜려면 install.sh를 다시 실행한다.
#       zsh custom/uninstall.sh --all       모든 기능과 자동 재적용을 끈다.
# 기능이름: glow · tab-title-stable · window-reuse · tab-space-number
set -e
S=$HOME/.local/share/ai-native/eldo-custom
[[ -n "$1" ]] || { sed -n 3,5p ${0:A}; exit 1; }
[[ -f $S/source/uninstall.sh ]] || { echo "설치 기록이 없습니다: $S/source"; exit 1; }
zsh $S/source/uninstall.sh "$1"
