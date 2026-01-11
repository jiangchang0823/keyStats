#!/bin/bash

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 项目路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_NAME="KeyStats"
SCHEME="KeyStats"
CONFIGURATION="Release"
APP_NAME="KeyStats.app"
INSTALL_PATH="/Applications/$APP_NAME"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  KeyStats 构建脚本${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 进入项目目录
cd "$PROJECT_DIR"

# 关闭正在运行的应用
echo -e "${YELLOW}[1/5] 关闭正在运行的 KeyStats...${NC}"
killall "$PROJECT_NAME" 2>/dev/null && echo "  已关闭" || echo "  未在运行"

# 清理并构建
echo -e "${YELLOW}[2/5] 清理旧的构建...${NC}"
xcodebuild -project "$PROJECT_NAME.xcodeproj" -scheme "$SCHEME" -configuration "$CONFIGURATION" clean 2>&1 | grep -E "(Clean|error:)" || true

echo -e "${YELLOW}[3/5] 构建 Release 版本...${NC}"
BUILD_OUTPUT=$(xcodebuild -project "$PROJECT_NAME.xcodeproj" -scheme "$SCHEME" -configuration "$CONFIGURATION" build 2>&1)

if echo "$BUILD_OUTPUT" | grep -q "BUILD SUCCEEDED"; then
    echo -e "  ${GREEN}构建成功${NC}"
else
    echo -e "  ${RED}构建失败${NC}"
    echo "$BUILD_OUTPUT" | grep -E "(error:|warning:)" | head -20
    exit 1
fi

# 获取构建产物路径
BUILD_DIR=$(xcodebuild -project "$PROJECT_NAME.xcodeproj" -scheme "$SCHEME" -configuration "$CONFIGURATION" -showBuildSettings 2>/dev/null | grep -m 1 "BUILT_PRODUCTS_DIR" | awk '{print $3}')
APP_PATH="$BUILD_DIR/$APP_NAME"

if [ ! -d "$APP_PATH" ]; then
    echo -e "${RED}错误: 找不到构建产物 $APP_PATH${NC}"
    exit 1
fi

# 复制到 Applications
echo -e "${YELLOW}[4/5] 安装到 $INSTALL_PATH...${NC}"
rm -rf "$INSTALL_PATH"
cp -R "$APP_PATH" "$INSTALL_PATH"
echo -e "  ${GREEN}安装完成${NC}"

# 显示应用信息
echo -e "${YELLOW}[5/5] 应用信息${NC}"
APP_VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$INSTALL_PATH/Contents/Info.plist" 2>/dev/null || echo "unknown")
APP_BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$INSTALL_PATH/Contents/Info.plist" 2>/dev/null || echo "unknown")
APP_SIZE=$(du -sh "$INSTALL_PATH" | cut -f1)

echo "  版本: $APP_VERSION ($APP_BUILD)"
echo "  大小: $APP_SIZE"
echo "  路径: $INSTALL_PATH"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  构建完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "如果是首次安装或权限有问题，请："
echo "1. 打开 系统设置 → 隐私与安全性 → 辅助功能"
echo "2. 移除旧的 KeyStats（如果有）"
echo "3. 添加 /Applications/KeyStats.app"
echo ""

# 询问是否启动（非交互式模式下自动启动）
if [ -t 0 ]; then
    read -p "是否立即启动 KeyStats? [Y/n] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]] || [[ -z $REPLY ]]; then
        echo "启动 KeyStats..."
        open "$INSTALL_PATH"
    fi
else
    echo "启动 KeyStats..."
    open "$INSTALL_PATH"
fi
