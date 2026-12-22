#!/bin/zsh
# glow 기능의 보조 프로그램(eldo-glow)을 빌드하고 LaunchAgent com.visionhub.eldo-glow로 등록한다.
# 빌드 실패 시 bin/의 빌드본(arm64, macOS 14+)을 쓴다. 엔진 install.sh가 호출한다.
set -e
D=${0:A:h}; S=$HOME/.local/share/ai-native/eldo-custom; B=$S/bin; U=$(id -u); LA=$HOME/Library/LaunchAgents
mkdir -p $B
if swiftc -O -o $B/eldo-glow.new $D/eldo-glow.swift 2>/dev/null; then mv $B/eldo-glow.new $B/eldo-glow
else [[ -f $D/bin/eldo-glow-arm64-macos14 ]] || { echo "glow: 빌드 실패. 'xcode-select --install'로 명령행 도구를 설치한 뒤 다시 실행하세요."; exit 1; }
  cp $D/bin/eldo-glow-arm64-macos14 $B/eldo-glow; chmod +x $B/eldo-glow; codesign -s - -f $B/eldo-glow 2>/dev/null || true; echo "glow: 빌드 실패, 빌드본 사용"; fi
cat > $LA/com.visionhub.eldo-glow.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.visionhub.eldo-glow</string>
<key>ProgramArguments</key><array><string>$B/eldo-glow</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
<key>ProcessType</key><string>Interactive</string>
<key>LimitLoadToSessionType</key><string>Aqua</string>
<key>StandardErrorPath</key><string>$S/eldo-glow.log</string>
</dict></plist>
PL
plutil -lint $LA/com.visionhub.eldo-glow.plist >/dev/null
launchctl bootout gui/$U $LA/com.visionhub.eldo-glow.plist 2>/dev/null || true
launchctl bootstrap gui/$U $LA/com.visionhub.eldo-glow.plist
echo "glow: 설치 완료"
