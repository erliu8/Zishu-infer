#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
  echo -e "${BLUE[INFO]} $1 ${NC}"
}

log_success() {
  echo -e "${GREEN[SUCCESS]} $1 ${NC}"
}

log_warning() {
  echo -e "${YELLOW[WARNING]} $1 ${NC}"
}

log_error() {
  echo -e "${RED[ERROR]} $1 ${NC}"
}

check_command(){
  if command -v "$1" $> /dev/null; then
    log_success "$1 已安装"
  else
    log_error "$1 未安装"
    return 1
  fi
}

log_info "检测操作系统..."
OS="$(uname -s)"
case "${OS}" in
    Linux*)     PLATFORM=Linux;;
    Darwin*)    PLATFORM=Mac;;
    CYGWIN*)    PLATFORM=Cygwin;;
    MINGW*)     PLATFORM=MinGw;;
    MSYS*)      PLATFORM=Git-Bash;;
    *)          PLATFORM="UNKNOWN:${OS}"
esac
log_info "当前平台: ${PLATFORM}"

# tools
log_info "检查必要工具..."

MISSING_TOOLS=()
if ! check_command git; then
    MISSING_TOOLS+=("git")
fi

if ! check_command cmake; then
    MISSING_TOOLS+=("cmake")
fi

if ! check_command g++; then
  if ! check_command clang++; then
      MISSING_TOOLS+=("g++ or clang")
  fi
fi

if [ ${#MISSING_TOOLS[@]} -ne 0 ]; then
    log_error "缺少以下工具: ${MISSING_TOOLS[*]}"
    log_info "请先安装这些工具后再运行此脚本"

    # 提供安装建议
    if [ "$PLATFORM" = "Linux" ]; then
        log_info "在 Ubuntu/Debian 上运行: sudo apt-get install git cmake build-essential"
        log_info "在 CentOS/RHEL 上运行: sudo yum install git cmake gcc-c++"
    elif [ "$PLATFORM" = "Mac" ]; then
        log_info "运行: brew install git cmake"
    fi

    exit 1
fi

log_success "所有必需工具已就绪"


log_info "检查可选工具..."

# CUDA
if check_command nvcc; then
    CUDA_AVAILABLE=1
    CUDA_VERSION=$(nvcc --version | grep "release" | awk '{print $5}' | cut -d',' -f1)
    log_info "CUDA 版本: ${CUDA_VERSION}"
else
    CUDA_AVAILABLE=0
    log_warning "未检测到 CUDA，GPU 加速将不可用"
fi

# Python（用于脚本和工具）
if check_command python3; then
    PYTHON_VERSION=$(python3 --version | awk '{print $2}')
    log_info "Python 版本: ${PYTHON_VERSION}"
fi

# 初始化llama.cpp(done)

# 创建目录(done)

# cmake构建(done)

# 编译
read -p "是否立即编译项目？(y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    log_info "开始编译..."

    # 检测 CPU 核心数
    if [ "$PLATFORM" = "Linux" ]; then
        CORES=$(nproc)
    elif [ "$PLATFORM" = "Mac" ]; then
        CORES=$(sysctl -n hw.ncpu)
    elif [ "$PLATFORM" = "Windows" ]; then
        CORES=$(wmic cpu get NumberOfLogicalProcessors /value | findstr /r [0-9] | awk -F= '{print $2}')
    else
        CORES=4
    fi

    log_info "使用 ${CORES} 个核心并行编译..."
    cmake --build build --config Release -j${CORES}

    log_success "编译完成！"
    log_info "可执行文件位于: build/bin/zishu_infer"
else
    log_info "跳过编译，稍后可运行: cmake --build build --config Release"
fi

# 下载测试模型
read -p "是否下载测试模型？(y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    log_info "下载测试模型（TinyLlama-1.1B）..."

    MODEL_URL="https://huggingface.co/TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF/resolve/main/tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf"
    MODEL_FILE="data/models/tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf"

    if [ -f "$MODEL_FILE" ]; then
        log_info "模型已存在，跳过下载"
    else
        if command -v wget &> /dev/null; then
            wget -O "$MODEL_FILE" "$MODEL_URL"
        elif command -v curl &> /dev/null; then
            curl -L -o "$MODEL_FILE" "$MODEL_URL"
        else
            log_error "需要 wget 或 curl 来下载模型"
        fi

        if [ -f "$MODEL_FILE" ]; then
            log_success "模型下载完成"
        fi
    fi
fi

echo ""
log_success "=========================================="
log_success "  Zishu Infer 初始化完成！"
log_success "=========================================="
