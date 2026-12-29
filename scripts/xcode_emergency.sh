#!/usr/bin/env bash
set -euo pipefail

# SSQQuant Xcode 一键应急原地过渡脚本
# 作用：当苹果接口变更导致 SideStore / AltStore 暂时无法登录（如 -20970）时，
# 用免费个人 Apple ID + 与 SideStore/AltStore 完全一致的 Bundle ID
# （com.personal.ssqquant.app.<TEAM_ID>）生成无 App Groups / 无 Widget 的应急工程，
# 直接在手机上原地覆盖续签，100% 保留选号本、实买账单与快照数据。

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
APP_DIR="${REPO_ROOT}/SSQApp"
TEMPLATE_SPEC="${APP_DIR}/project.xcode-emergency.yml"
GENERATED_SPEC="${APP_DIR}/.xcode-emergency.generated.yml"

TEAM_ID=""
DRY_RUN=0
NO_OPEN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --team-id)
      TEAM_ID="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --no-open)
      NO_OPEN=1
      shift
      ;;
    -h|--help)
      echo "用法: ./scripts/xcode_emergency.sh [--team-id <10位TeamID>] [--dry-run] [--no-open]"
      exit 0
      ;;
    *)
      echo "未知参数: $1"
      exit 1
      ;;
  esac
done

echo "=== SSQQuant Xcode 应急原地保数据过渡工具 ==="

# 1. 自动检测 Xcode.app（优先 /Applications/Xcode.app，回退 ~/Downloads/Xcode.app）
XCODE_APP=""
if [[ -d "/Applications/Xcode.app" ]]; then
  XCODE_APP="/Applications/Xcode.app"
elif [[ -d "${HOME}/Downloads/Xcode.app" ]]; then
  XCODE_APP="${HOME}/Downloads/Xcode.app"
fi

if [[ -z "${XCODE_APP}" && "${DRY_RUN}" -eq 0 ]]; then
  echo ""
  echo "❌ 未检测到 Xcode.app（已检查 /Applications/Xcode.app 与 ~/Downloads/Xcode.app）。"
  echo "请先下载安装 Xcode："
  echo "  • Mac App Store: https://apps.apple.com/app/xcode/id497799835"
  echo "  • Developer 官网: https://developer.apple.com/download/all/?q=Xcode"
  echo "安装并打开 Xcode 同意协议、登录免费 Apple ID 后，再重新运行本脚本。"
  exit 1
fi

if [[ "${XCODE_APP}" == "${HOME}/Downloads/Xcode.app" ]]; then
  echo "ℹ️ 检测到 Xcode 位于 ~/Downloads/Xcode.app（不影响使用；有空时可退出 Xcode 后拖入「应用程序」归位）"
fi

# 2. 检查 xcode-select（仅提醒，不阻断 Xcode GUI 打开工程）
DEV_DIR="$(xcode-select -p 2>/dev/null || true)"
if [[ "${DRY_RUN}" -eq 0 && "${DEV_DIR}" != *"/Xcode.app/Contents/Developer"* ]]; then
  echo "⚠️ 当前 xcode-select 指向: ${DEV_DIR:-未配置}（不影响在 Xcode 中打开与编译；如需命令行工具切换可运行: sudo xcode-select -s \"${XCODE_APP}/Contents/Developer\"）"
fi

# 3. 检查 xcodegen
if ! command -v xcodegen >/dev/null 2>&1 && [[ "${DRY_RUN}" -eq 0 ]]; then
  if command -v brew >/dev/null 2>&1; then
    echo "📦 未检测到 xcodegen，正在通过 Homebrew 安装..."
    brew install xcodegen
  else
    echo "❌ 未检测到 xcodegen 且未找到 Homebrew，请手动安装 xcodegen 后重试。"
    exit 1
  fi
fi

# 4. 自动检测或交互输入 10 位 Team ID
if [[ -z "${TEAM_ID}" ]]; then
  DETECTED_ID="$(security find-identity -v -p codesigning 2>/dev/null | sed -nE 's/.*\(([A-Z0-9]{10})\).*/\1/p' | head -n 1 || true)"
  DETECTED_SRC="本机钥匙串"
  if [[ -z "${DETECTED_ID}" ]]; then
    ALTSERVER_CERTS_DIR="${HOME}/Library/Application Support/com.rileytestut.AltServer/Certificates"
    if [[ -d "${ALTSERVER_CERTS_DIR}" ]]; then
      for cert_file in "${ALTSERVER_CERTS_DIR}"/*.p12; do
        [[ -e "${cert_file}" ]] || continue
        stem="$(basename "${cert_file}" .p12 | tr '[:lower:]' '[:upper:]')"
        if [[ "${stem}" =~ ^[A-Z0-9]{10}$ ]]; then
          DETECTED_ID="${stem}"
          DETECTED_SRC="AltServer 本地证书目录"
          break
        fi
      done
    fi
  fi
  if [[ -n "${DETECTED_ID}" ]]; then
    echo "🔎 在${DETECTED_SRC}检测到开发团队 ID: ${DETECTED_ID}"
    if [[ "${DRY_RUN}" -eq 1 ]]; then
      TEAM_ID="${DETECTED_ID}"
    else
      read -r -p "按回车直接使用 ${DETECTED_ID}，或输入其他 10 位 Team ID: " INPUT_ID
      TEAM_ID="${INPUT_ID:-${DETECTED_ID}}"
    fi
  elif [[ "${DRY_RUN}" -eq 1 ]]; then
    TEAM_ID="ABCDE12345"
  else
    echo ""
    echo "请填写你的 10 位 Apple Team ID（必须与之前 AltStore / SideStore 使用的同一 Apple ID 对应）："
    echo "  获取方式 1：打开 Xcode → Settings → Accounts → 选中 Apple ID → Manage Certificates（证书括号里的 10 位字母数字）"
    echo "  获取方式 2：查看手机 AltStore / SideStore 中 SSQQuant 的 Bundle ID 后缀（com.personal.ssqquant.app.<10位ID>）"
    read -r -p "请输入 10 位 Team ID: " TEAM_ID
  fi
fi

TEAM_ID="$(echo "${TEAM_ID}" | tr '[:lower:]' '[:upper:]' | tr -d '[:space:]')"
if [[ ! "${TEAM_ID}" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "❌ Team ID 格式不正确（应为 10 位大写字母或数字），当前输入: '${TEAM_ID}'"
  exit 1
fi

# 5. 生成应急 XcodeGen YAML
sed "s/__TEAM_ID__/${TEAM_ID}/g" "${TEMPLATE_SPEC}" > "${GENERATED_SPEC}"
echo "✅ 已生成应急配置: ${GENERATED_SPEC}"
echo "   • Bundle ID: com.personal.ssqquant.app.${TEAM_ID}（与 AltStore/SideStore 原地一致）"
echo "   • 已暂时移除 App Groups 与 Widget 扩展（适配免费个人团队，不丢主 App 本地数据）"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "🧪 Dry-run 完成（未执行 xcodegen generate / open Xcode）。"
  exit 0
fi

# 6. 生成工程并打开 Xcode
(cd "${APP_DIR}" && xcodegen generate --spec "${GENERATED_SPEC}")
echo "✅ 已生成工程: ${APP_DIR}/SSQQuantEmergency.xcodeproj"
if [[ "${NO_OPEN}" -eq 0 ]]; then
  open -a "${XCODE_APP}" "${APP_DIR}/SSQQuantEmergency.xcodeproj"
else
  echo "ℹ️ 已指定 --no-open，跳过自动打开 Xcode。"
fi

echo ""
echo "=== 接下来只需在 Xcode 点 2 下 ==="
echo "1. 用数据线连接 iPhone，在 Xcode 顶部设备栏选择你的 iPhone；"
echo "2. 按 Cmd+R（或点左上角 ▶ Run）编译并原地覆盖安装到手机；"
echo "   （提示：若需在手机「设置 → 通用 → VPN 与设备管理」信任证书，信任一次即可）"
echo "3. 等 SideStore 修复后，用同一 Apple ID 在 SideStore 订阅更新源并覆盖安装，即可恢复桌面小组件与免电脑自动续签。"
