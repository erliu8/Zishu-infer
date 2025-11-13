# ZishuInfer M1 文件结构

> **设计原则**: 最小可用 + 可持续演进

## 项目结构

```
zishu_infer/
│
├── CMakeLists.txt                    # 根构建配置
├── README.md                         # 项目说明
├── LICENSE                           # 开源许可证
├── .gitignore                        # Git忽略规则
├── .gitmodules                       # Git子模块配置
├── VERSION                           # 版本号 (0.1.0-alpha)
│
├── include/                          # 公共头文件 (对外API)
│   └── zishu_infer/
│       ├── zishu_infer.h            # 主头文件
│       ├── types.h                  # 类型定义
│       └── version.h                # 版本信息
│
├── src/                              # 源代码实现
│   ├── CMakeLists.txt               # 源码构建配置
│   │
│   ├── core/                        # 核心功能 (M1重点)
│   │   ├── model_loader.h
│   │   ├── model_loader.cpp         # 模型加载
│   │   ├── inference_engine.h
│   │   ├── inference_engine.cpp     # 推理引擎
│   │   ├── context_manager.h
│   │   └── context_manager.cpp      # 上下文管理
│   │
│   ├── utils/                       # 工具类 (M1基础)
│   │   ├── logger.h
│   │   ├── logger.cpp               # 日志工具
│   │   ├── config.h
│   │   ├── config.cpp               # 配置解析
│   │   └── error.h                  # 错误定义
│   │
│   └── internal/                    # 内部实现 (预留)
│       └── .gitkeep                 # 占位,M2+使用
│
├── tests/                            # 测试代码
│   ├── CMakeLists.txt               # 测试构建配置
│   │
│   ├── unit/                        # 单元测试 (M1必需)
│   │   ├── test_model_loader.cpp
│   │   ├── test_inference.cpp
│   │   └── test_utils.cpp
│   │
│   ├── integration/                 # 集成测试 (M2+)
│   │   └── .gitkeep
│   │
│   └── fixtures/                    # 测试数据
│       ├── test_model.gguf          # 小型测试模型
│       └── test_prompts.json        # 测试提示词
│
├── examples/                         # 示例代码
│   ├── CMakeLists.txt               # 示例构建配置
│   ├── simple_inference.cpp         # 基础推理示例
│   ├── batch_inference.cpp          # 批量推理示例
│   └── README.md                    # 示例说明
│
├── third_party/                      # 第三方依赖
│   ├── llama.cpp/                   # Git submodule
│   └── json/                        # nlohmann/json (header-only)
│
├── config/                           # 配置文件
│   ├── development.json             # 开发配置
│   ├── models.json                  # 模型配置
│   └── schema.json                  # 配置JSON Schema
│
├── scripts/                          # 脚本工具
│   ├── setup.sh                     # 环境搭建
│   ├── build.sh                     # 编译脚本
│   ├── test.sh                      # 测试脚本
│   ├── format.sh                    # 代码格式化
│   └── download_test_model.sh       # 下载测试模型
│
├── docs/                             # 文档
│   ├── API.md                       # API文档
│   ├── DEVELOPMENT.md               # 开发指南
│   ├── ARCHITECTURE.md              # 架构说明
│   └── CHANGELOG.md                 # 变更日志
│
├── benchmarks/                       # 性能测试 (预留)
│   └── .gitkeep
│
├── deployment/                       # 部署配置 (预留,M4+)
│   └── .gitkeep
│
├── monitoring/                       # 监控配置 (预留,M4+)
│   └── .gitkeep
│
└── .github/                          # CI/CD配置
    └── workflows/
        ├── build-and-test.yml       # M1: 构建和测试
        └── code-quality.yml         # M1: 代码质量检查
```

## 核心文件内容

### 1. 根 CMakeLists.txt

```cmake
cmake_minimum_required(VERSION 3.20)
project(ZishuInfer VERSION 0.1.0 LANGUAGES CXX)

# C++20标准
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 编译选项
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
option(BUILD_TESTS "Build tests" ON)
option(BUILD_EXAMPLES "Build examples" ON)

# 第三方依赖
add_subdirectory(third_party/llama.cpp)

# 源码
add_subdirectory(src)

# 测试
if(BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

# 示例
if(BUILD_EXAMPLES)
    add_subdirectory(examples)
endif()
```

### 2. include/zishu_infer/zishu_infer.h

```cpp
#pragma once

#include <string>
#include <vector>
#include <memory>
#include "types.h"

namespace zishu {

// 推理引擎类
class InferenceEngine {
public:
    // 构造函数
    explicit InferenceEngine(const std::string& config_path);
    ~InferenceEngine();

    // 加载模型
    bool loadModel(const std::string& model_path);
    
    // 单次推理
    std::string infer(const std::string& prompt, 
                     const InferenceParams& params = {});
    
    // 流式推理
    void inferStream(const std::string& prompt,
                    StreamCallback callback,
                    const InferenceParams& params = {});
    
    // 获取模型信息
    ModelInfo getModelInfo() const;
    
    // 卸载模型
    void unloadModel();

private:
    class Impl;
    std::unique_ptr<Impl> impl_;
};

// 版本信息
struct Version {
    int major;
    int minor;
    int patch;
    std::string toString() const;
};

Version getVersion();

} // namespace zishu
```

### 3. include/zishu_infer/types.h

```cpp
#pragma once

#include <string>
#include <functional>
#include <cstdint>

namespace zishu {

// 推理参数
struct InferenceParams {
    int max_tokens = 512;           // 最大生成token数
    float temperature = 0.7f;       // 温度
    float top_p = 0.9f;            // Top-p采样
    int top_k = 40;                // Top-k采样
    float repeat_penalty = 1.1f;   // 重复惩罚
    int n_threads = 4;             // 线程数
};

// 模型信息
struct ModelInfo {
    std::string name;              // 模型名称
    std::string path;              // 模型路径
    uint64_t size_bytes;           // 模型大小
    int n_params;                  // 参数量
    std::string architecture;      // 架构类型
    bool is_loaded;                // 是否已加载
};

// 流式回调函数
using StreamCallback = std::function<void(const std::string& token, bool is_final)>;

// 错误码
enum class ErrorCode {
    OK = 0,
    MODEL_NOT_FOUND = 1,
    MODEL_LOAD_FAILED = 2,
    INFERENCE_FAILED = 3,
    INVALID_PARAMS = 4,
    OUT_OF_MEMORY = 5
};

} // namespace zishu
```

### 4. config/development.json

```json
{
  "version": "0.1.0",
  "log_level": "debug",
  "model": {
    "default_path": "./models",
    "cache_size_mb": 2048,
    "n_threads": 4,
    "use_mmap": true,
    "use_mlock": false
  },
  "inference": {
    "max_tokens": 512,
    "temperature": 0.7,
    "top_p": 0.9,
    "top_k": 40,
    "repeat_penalty": 1.1
  },
  "performance": {
    "batch_size": 512,
    "n_ctx": 2048,
    "n_gpu_layers": 0
  }
}
```

### 5. scripts/setup.sh

```bash
#!/bin/bash
set -e

echo "🚀 Setting up ZishuInfer development environment..."

# 检查依赖
command -v cmake >/dev/null 2>&1 || { echo "❌ CMake not found"; exit 1; }
command -v git >/dev/null 2>&1 || { echo "❌ Git not found"; exit 1; }

# 初始化子模块
echo "📦 Initializing submodules..."
git submodule update --init --recursive

# 下载测试模型
echo "📥 Downloading test model..."
./scripts/download_test_model.sh

# 创建构建目录
echo "📁 Creating build directory..."
mkdir -p build

echo "✅ Setup complete! Run './scripts/build.sh' to build."
```

### 6. scripts/build.sh

```bash
#!/bin/bash
set -e

BUILD_TYPE=${1:-Debug}
BUILD_DIR="build"

echo "🔨 Building ZishuInfer (${BUILD_TYPE})..."

# 配置
cmake -B ${BUILD_DIR} \
    -DCMAKE_BUILD_TYPE=${BUILD_TYPE} \
    -DBUILD_TESTS=ON \
    -DBUILD_EXAMPLES=ON

# 编译
cmake --build ${BUILD_DIR} -j$(nproc)

echo "✅ Build complete!"
echo "📍 Binary: ${BUILD_DIR}/src/libzishu_infer.so"
echo "🧪 Run tests: ./scripts/test.sh"
```

### 7. scripts/test.sh

```bash
#!/bin/bash
set -e

BUILD_DIR="build"

echo "🧪 Running tests..."

# 运行测试
cd ${BUILD_DIR}
ctest --output-on-failure --verbose

echo "✅ All tests passed!"
```

### 8. .github/workflows/build-and-test.yml

```yaml
name: Build and Test

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  build:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
      with:
        submodules: recursive
    
    - name: Install dependencies
      run: |
        sudo apt-get update
        sudo apt-get install -y cmake build-essential
    
    - name: Build
      run: |
        chmod +x scripts/build.sh
        ./scripts/build.sh Release
    
    - name: Run tests
      run: |
        chmod +x scripts/test.sh
        ./scripts/test.sh
    
    - name: Upload artifacts
      uses: actions/upload-artifact@v3
      with:
        name: zishu-infer-build
        path: build/src/libzishu_infer.so
```

### 9. README.md

```markdown
# ZishuInfer

> 基于 llama.cpp 的 Zishu 生态专属推理引擎

## 状态

- **版本**: 0.1.0-alpha (M1)
- **状态**: 开发中
- **目标**: 基础推理可用

## 快速开始

### 环境要求

- CMake 3.20+
- C++20 编译器 (GCC 10+, Clang 12+)
- Git

### 编译

```bash
# 1. 克隆仓库
git clone https://github.com/your-org/zishu_infer.git
cd zishu_infer

# 2. 环境搭建
./scripts/setup.sh

# 3. 编译
./scripts/build.sh

# 4. 运行测试
./scripts/test.sh
```

### 使用示例

```cpp
#include <zishu_infer/zishu_infer.h>

int main() {
    // 创建引擎
    zishu::InferenceEngine engine("config/development.json");
    
    // 加载模型
    engine.loadModel("models/llama-7b.gguf");
    
    // 推理
    auto response = engine.infer("Hello, world!");
    std::cout << response << std::endl;
    
    return 0;
}
```

## M1 里程碑

- [x] 项目结构搭建
- [ ] llama.cpp 集成
- [ ] 基础模型加载
- [ ] 简单推理接口
- [ ] 单元测试框架

## 开发

参见 [DEVELOPMENT.md](docs/DEVELOPMENT.md)

## 许可证

MIT License
```

## 演进路径

### M1 → M2 (多模型管理)

```diff
src/
+ ├── scheduler/                     # 新增调度器
+ │   ├── model_registry.cpp
+ │   └── resource_manager.cpp
  └── core/
+     └── multi_model_engine.cpp    # 扩展引擎
```

### M2 → M3 (智能调度)

```diff
src/
+ ├── analytics/                     # 新增分析器
+ │   ├── task_analyzer.cpp
+ │   └── performance_predictor.cpp
```

### M3 → M4 (生态集成)

```diff
src/
+ ├── api/                           # 新增API层
+ │   ├── grpc_server.cpp
+ │   └── rest_server.cpp
+ 
deployment/                          # 启用部署配置
+ ├── docker/
+ └── kubernetes/
```

### M4 → M5 (生产就绪)

```diff
+ monitoring/                        # 启用监控
+ ├── prometheus/
+ └── grafana/
+ 
src/
+ ├── security/                      # 新增安全模块
+ └── recovery/                      # 新增恢复模块
```

## 关键设计决策

### 1. 目录预留策略
- **立即创建**: 核心功能目录 (src/core, tests/unit)
- **占位符**: 未来功能目录 (.gitkeep)
- **文档说明**: 在 README 中标注演进路径

### 2. 依赖管理
- **Git Submodule**: llama.cpp (方便跟踪上游更新)
- **Header-only**: nlohmann/json (减少编译依赖)
- **系统库**: 使用 CMake find_package

### 3. 配置分层
```
development.json    # M1: 开发配置
staging.json        # M4: 预发布配置 (待添加)
production.json     # M5: 生产配置 (待添加)
```

### 4. 测试策略
- **M1**: 单元测试 (核心功能)
- **M2**: 集成测试 (多模型交互)
- **M3**: 性能测试 (调度效率)
- **M4**: 压力测试 (生产负载)

## M1 开发检查清单

### Week 1
- [ ] 完成项目结构搭建
- [ ] 集成 llama.cpp 子模块
- [ ] 实现 ModelLoader 类
- [ ] 实现基础日志和配置
- [ ] 编写单元测试框架

### Week 2
- [ ] 实现 InferenceEngine 类
- [ ] 实现单次推理接口
- [ ] 完成单元测试覆盖
- [ ] 编写示例代码
- [ ] 完善 API 文档
- [ ] CI/CD 流程验证

## 成功标准

- ✅ 编译通过 (无警告)
- ✅ 所有单元测试通过
- ✅ 示例代码可运行
- ✅ 加载 7B 模型成功
- ✅ 推理延迟 < 200ms (首token)
- ✅ 内存占用 < 8GB
- ✅ 代码覆盖率 > 70%

## 下一步

完成 M1 后:
1. 代码审查和重构
2. 性能基准测试
3. 开始 M2 规划
4. 社区反馈收集
