#!/bin/bash
# 登入頁按鈕判斷＋連網判斷＋網路狀態追蹤測試（不需要網路）
# 用法：run.sh            測目前的程式
#       run.sh <舊版資料夾>  拿同一套測試跑舊版 Sources（該資料夾要有 Sources/ 和 tools/portal-test/adapter.swift）
set -euo pipefail
cd "$(dirname "$0")/../.."
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
ROOT="${1:-.}"
if [ -d "$ROOT/Sources/Core" ]; then
    C="$ROOT/Sources/Core"
    SRCS=("$C/PortalScript.swift" "$C/CaptiveProbe.swift" "$C/CaptiveModels.swift" "$C/NetworkTracker.swift")
    [ -f "$C/ScopedHTTP.swift" ] && SRCS+=("$C/ScopedHTTP.swift")
else   # 拆出 Core 之前的舊版
    SRCS=("$ROOT/Sources/PortalScript.swift" "$ROOT/Sources/Probe.swift" "$ROOT/Sources/Store.swift")
    [ -f "$ROOT/Sources/NetworkTracker.swift" ] && SRCS+=("$ROOT/Sources/NetworkTracker.swift")
fi
OUT="$(mktemp -d)/portal-test"
swiftc -swift-version 5 -target arm64-apple-macos14.0 -o "$OUT" \
    "${SRCS[@]}" "$ROOT/tools/portal-test/adapter.swift" tools/portal-test/main.swift
"$OUT"
