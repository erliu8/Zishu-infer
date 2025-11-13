# ZishuInfer M1 开发路线图

> **目标**: 2周内完成基础推理功能
> **交付物**: 可加载模型并完成推理的最小可用版本

## 时间规划

```
Week 1: 基础设施 + 模型加载
Week 2: 推理引擎 + 测试完善
```

---

## Week 1: 基础设施 + 模型加载 (Day 1-7)

### Day 1: 项目搭建 (8小时)

#### 上午 (4h): 项目初始化
- [ ] 创建项目目录结构
- [ ] 初始化 Git 仓库
- [ ] 配置 `.gitignore` 和 `.gitmodules`
- [ ] 添加 llama.cpp 子模块
- [ ] 编写根 `CMakeLists.txt`

**产出**:
```bash
zishu_infer/
├── CMakeLists.txt
├── .gitignore
├── .gitmodules
└── third_party/llama.cpp/
```

#### 下午 (4h): 构建系统
- [ ] 配置 CMake 构建选项
- [ ] 集成 llama.cpp 编译
- [ ] 编写 `scripts/setup.sh`
- [ ] 编写 `scripts/build.sh`
- [ ] 验证编译流程

**验证**: `./scripts/build.sh` 成功编译

---

### Day 2: 基础工具类 (8小时)

#### 上午 (4h): 日志系统
- [ ] 实现 `utils/logger.h` 接口
- [ ] 实现 `utils/logger.cpp` (基于 spdlog 或简单实现)
- [ ] 支持多级别日志 (DEBUG/INFO/WARN/ERROR)
- [ ] 支持文件和控制台输出
- [ ] 编写日志单元测试

**代码示例**:
```cpp
// utils/logger.h
class Logger {
public:
    enum Level { DEBUG, INFO, WARN, ERROR };
    static void init(Level level);
    static void log(Level level, const std::string& msg);
};
```

#### 下午 (4h): 配置管理
- [ ] 实现 `utils/config.h` 接口
- [ ] 实现 `utils/config.cpp` (JSON解析)
- [ ] 集成 nlohmann/json
- [ ] 创建 `config/development.json`
- [ ] 编写配置单元测试

**代码示例**:
```cpp
// utils/config.h
class Config {
public:
    bool load(const std::string& path);
    std::string getString(const std::string& key);
    int getInt(const std::string& key);
    float getFloat(const std::string& key);
};
```

**产出**: 可用的日志和配置系统

---

### Day 3: 错误处理 + 类型定义 (8小时)

#### 上午 (4h): 错误处理
- [ ] 定义 `utils/error.h` 错误码
- [ ] 实现异常类 `ZishuException`
- [ ] 实现错误信息格式化
- [ ] 编写错误处理测试

**代码示例**:
```cpp
// utils/error.h
enum class ErrorCode {
    OK = 0,
    MODEL_NOT_FOUND = 1,
    MODEL_LOAD_FAILED = 2,
    INFERENCE_FAILED = 3,
    INVALID_PARAMS = 4,
    OUT_OF_MEMORY = 5
};

class ZishuException : public std::exception {
public:
    ZishuException(ErrorCode code, const std::string& msg);
    const char* what() const noexcept override;
    ErrorCode code() const;
};
```

#### 下午 (4h): 类型定义
- [ ] 实现 `include/zishu_infer/types.h`
- [ ] 定义 `InferenceParams` 结构
- [ ] 定义 `ModelInfo` 结构
- [ ] 定义 `StreamCallback` 类型
- [ ] 编写类型测试

**产出**: 完整的类型系统和错误处理

---

### Day 4-5: 模型加载器 (16小时)

#### Day 4 上午 (4h): 接口设计
- [ ] 设计 `core/model_loader.h` 接口
- [ ] 定义模型加载流程
- [ ] 设计模型信息结构
- [ ] 规划内存管理策略

**接口设计**:
```cpp
// core/model_loader.h
class ModelLoader {
public:
    explicit ModelLoader(const Config& config);
    ~ModelLoader();
    
    // 加载模型
    bool load(const std::string& model_path);
    
    // 获取模型信息
    ModelInfo getInfo() const;
    
    // 获取 llama.cpp 上下文
    llama_context* getContext();
    llama_model* getModel();
    
    // 卸载模型
    void unload();
    
private:
    class Impl;
    std::unique_ptr<Impl> impl_;
};
```

#### Day 4 下午 (4h): 基础实现
- [ ] 实现模型文件验证
- [ ] 实现 llama.cpp 模型加载
- [ ] 实现模型参数解析
- [ ] 添加日志输出

#### Day 5 上午 (4h): 内存管理
- [ ] 实现内存映射 (mmap)
- [ ] 实现内存锁定 (mlock) 选项
- [ ] 实现 GPU 层数配置
- [ ] 优化内存分配

#### Day 5 下午 (4h): 测试和验证
- [ ] 编写 `tests/unit/test_model_loader.cpp`
- [ ] 测试模型加载成功场景
- [ ] 测试模型加载失败场景
- [ ] 测试内存管理
- [ ] 下载小型测试模型 (TinyLlama-1.1B)

**测试用例**:
```cpp
TEST_CASE("ModelLoader loads model successfully") {
    Config config;
    config.load("config/development.json");
    
    ModelLoader loader(config);
    REQUIRE(loader.load("tests/fixtures/test_model.gguf"));
    
    auto info = loader.getInfo();
    REQUIRE(info.is_loaded);
    REQUIRE(info.size_bytes > 0);
}
```

**产出**: 完整的模型加载功能

---

### Day 6: 上下文管理 (8小时)

#### 上午 (4h): 上下文管理器
- [ ] 实现 `core/context_manager.h`
- [ ] 实现 `core/context_manager.cpp`
- [ ] 管理 llama.cpp 上下文生命周期
- [ ] 实现上下文参数配置

**代码示例**:
```cpp
// core/context_manager.h
class ContextManager {
public:
    explicit ContextManager(llama_model* model, const Config& config);
    ~ContextManager();
    
    // 创建上下文
    bool createContext(int n_ctx, int n_batch);
    
    // 重置上下文
    void reset();
    
    // 获取上下文
    llama_context* getContext();
    
    // 获取上下文大小
    int getContextSize() const;
    
private:
    llama_model* model_;
    llama_context* ctx_;
    int n_ctx_;
    int n_batch_;
};
```

#### 下午 (4h): 测试和集成
- [ ] 编写上下文管理测试
- [ ] 集成到 ModelLoader
- [ ] 验证上下文创建和销毁
- [ ] 内存泄漏检测

**产出**: 可用的上下文管理系统

---

### Day 7: Week 1 总结和调整 (8小时)

#### 上午 (4h): 代码审查
- [ ] 代码格式化 (`scripts/format.sh`)
- [ ] 代码质量检查 (cppcheck)
- [ ] 修复编译警告
- [ ] 优化代码结构

#### 下午 (4h): 文档和集成
- [ ] 编写 `docs/API.md` (已完成部分)
- [ ] 编写 `docs/DEVELOPMENT.md`
- [ ] 更新 `README.md`
- [ ] 集成测试验证

**Week 1 检查点**:
- ✅ 项目可编译
- ✅ 日志系统可用
- ✅ 配置系统可用
- ✅ 模型可加载
- ✅ 单元测试通过

---

## Week 2: 推理引擎 + 测试完善 (Day 8-14)

### Day 8-9: 推理引擎核心 (16小时)

#### Day 8 上午 (4h): 接口设计
- [ ] 设计 `core/inference_engine.h` 接口
- [ ] 定义推理流程
- [ ] 设计 tokenization 接口
- [ ] 规划采样策略

**接口设计**:
```cpp
// core/inference_engine.h
class InferenceEngine {
public:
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
```

#### Day 8 下午 (4h): Tokenization
- [ ] 实现提示词 tokenization
- [ ] 实现 token 解码
- [ ] 处理特殊 token (BOS/EOS)
- [ ] 测试 tokenization

#### Day 9 上午 (4h): 采样实现
- [ ] 实现 temperature 采样
- [ ] 实现 top-k 采样
- [ ] 实现 top-p (nucleus) 采样
- [ ] 实现 repeat penalty

**代码示例**:
```cpp
// core/sampler.cpp
class Sampler {
public:
    llama_token sample(llama_context* ctx, 
                      const InferenceParams& params);
private:
    void applyTemperature(float temp);
    void applyTopK(int k);
    void applyTopP(float p);
    void applyRepeatPenalty(float penalty);
};
```

#### Day 9 下午 (4h): 推理循环
- [ ] 实现推理主循环
- [ ] 实现 token 生成
- [ ] 实现停止条件判断
- [ ] 添加性能日志

**产出**: 基础推理功能

---

### Day 10: 单次推理实现 (8小时)

#### 上午 (4h): 同步推理
- [ ] 实现 `infer()` 方法
- [ ] 处理提示词编码
- [ ] 执行推理循环
- [ ] 解码生成结果
- [ ] 错误处理

**实现示例**:
```cpp
std::string InferenceEngine::Impl::infer(
    const std::string& prompt, 
    const InferenceParams& params) {
    
    // 1. Tokenize prompt
    auto tokens = tokenize(prompt);
    
    // 2. Evaluate prompt
    llama_eval(ctx_, tokens.data(), tokens.size(), 0);
    
    // 3. Generate tokens
    std::string result;
    for (int i = 0; i < params.max_tokens; ++i) {
        auto token = sampler_.sample(ctx_, params);
        if (token == llama_token_eos(model_)) break;
        
        result += llama_token_to_str(ctx_, token);
    }
    
    return result;
}
```

#### 下午 (4h): 测试和优化
- [ ] 编写推理测试用例
- [ ] 测试不同参数组合
- [ ] 性能基准测试
- [ ] 优化推理速度

**产出**: 可用的单次推理功能

---

### Day 11: 流式推理实现 (8小时)

#### 上午 (4h): 流式接口
- [ ] 实现 `inferStream()` 方法
- [ ] 实现回调机制
- [ ] 实现 token 流式输出
- [ ] 处理异步场景

**实现示例**:
```cpp
void InferenceEngine::Impl::inferStream(
    const std::string& prompt,
    StreamCallback callback,
    const InferenceParams& params) {
    
    auto tokens = tokenize(prompt);
    llama_eval(ctx_, tokens.data(), tokens.size(), 0);
    
    for (int i = 0; i < params.max_tokens; ++i) {
        auto token = sampler_.sample(ctx_, params);
        if (token == llama_token_eos(model_)) {
            callback("", true);  // 结束标志
            break;
        }
        
        std::string token_str = llama_token_to_str(ctx_, token);
        callback(token_str, false);
    }
}
```

#### 下午 (4h): 测试和验证
- [ ] 编写流式推理测试
- [ ] 测试回调机制
- [ ] 测试中断处理
- [ ] 性能测试

**产出**: 可用的流式推理功能

---

### Day 12: 公共API实现 (8小时)

#### 上午 (4h): API封装
- [ ] 实现 `include/zishu_infer/zishu_infer.h`
- [ ] 使用 Pimpl 模式隐藏实现
- [ ] 实现版本信息接口
- [ ] 实现资源管理 (RAII)

**实现示例**:
```cpp
// src/zishu_infer.cpp
namespace zishu {

class InferenceEngine::Impl {
public:
    Impl(const std::string& config_path);
    
    ModelLoader loader_;
    ContextManager ctx_mgr_;
    Config config_;
    // ... 内部实现
};

InferenceEngine::InferenceEngine(const std::string& config_path)
    : impl_(std::make_unique<Impl>(config_path)) {}

InferenceEngine::~InferenceEngine() = default;

bool InferenceEngine::loadModel(const std::string& model_path) {
    return impl_->loader_.load(model_path);
}

// ... 其他方法实现

} // namespace zishu
```

#### 下午 (4h): 示例代码
- [ ] 编写 `examples/simple_inference.cpp`
- [ ] 编写 `examples/batch_inference.cpp`
- [ ] 编写 `examples/README.md`
- [ ] 验证示例可运行

**示例代码**:
```cpp
// examples/simple_inference.cpp
#include <zishu_infer/zishu_infer.h>
#include <iostream>

int main() {
    try {
        // 创建引擎
        zishu::InferenceEngine engine("config/development.json");
        
        // 加载模型
        if (!engine.loadModel("models/tinyllama-1.1b.gguf")) {
            std::cerr << "Failed to load model" << std::endl;
            return 1;
        }
        
        // 推理
        zishu::InferenceParams params;
        params.max_tokens = 100;
        params.temperature = 0.7f;
        
        auto response = engine.infer("Hello, world!", params);
        std::cout << "Response: " << response << std::endl;
        
        // 流式推理
        engine.inferStream("Tell me a story", 
            [](const std::string& token, bool is_final) {
                if (!is_final) {
                    std::cout << token << std::flush;
                } else {
                    std::cout << std::endl;
                }
            }, params);
        
    } catch (const zishu::ZishuException& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
```

**产出**: 完整的公共API和示例

---

### Day 13: 测试完善 (8小时)

#### 上午 (4h): 单元测试
- [ ] 完善所有单元测试
- [ ] 提高代码覆盖率 (目标 >70%)
- [ ] 添加边界条件测试
- [ ] 添加异常测试

**测试清单**:
```cpp
// tests/unit/test_inference.cpp
TEST_CASE("InferenceEngine basic inference") { }
TEST_CASE("InferenceEngine stream inference") { }
TEST_CASE("InferenceEngine handles invalid model") { }
TEST_CASE("InferenceEngine handles invalid params") { }
TEST_CASE("InferenceEngine memory management") { }
```

#### 下午 (4h): 集成测试
- [ ] 编写端到端测试
- [ ] 测试完整推理流程
- [ ] 测试多次推理
- [ ] 测试模型切换

**产出**: 完整的测试套件

---

### Day 14: 文档和发布准备 (8小时)

#### 上午 (4h): 文档完善
- [ ] 完善 `README.md`
- [ ] 完善 `docs/API.md`
- [ ] 编写 `docs/DEVELOPMENT.md`
- [ ] 编写 `docs/ARCHITECTURE.md`
- [ ] 更新 `CHANGELOG.md`

**文档结构**:
```markdown
# API.md
- 快速开始
- API 参考
  - InferenceEngine
  - InferenceParams
  - ModelInfo
- 错误处理
- 示例代码

# DEVELOPMENT.md
- 环境搭建
- 编译指南
- 测试指南
- 代码规范
- 贡献指南

# ARCHITECTURE.md
- 整体架构
- 模块设计
- 数据流
- 依赖关系
```

#### 下午 (4h): CI/CD和发布
- [ ] 配置 GitHub Actions
- [ ] 编写 `.github/workflows/build-and-test.yml`
- [ ] 编写 `.github/workflows/code-quality.yml`
- [ ] 验证 CI 流程
- [ ] 创建 v0.1.0-alpha 标签

**CI配置**:
```yaml
# .github/workflows/build-and-test.yml
name: Build and Test

on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
        with:
          submodules: recursive
      
      - name: Install dependencies
        run: sudo apt-get install -y cmake build-essential
      
      - name: Build
        run: ./scripts/build.sh Release
      
      - name: Test
        run: ./scripts/test.sh
      
      - name: Code coverage
        run: ./scripts/coverage.sh
```

**产出**: 完整的文档和 CI/CD

---

## M1 交付清单

### 功能清单
- [x] ✅ 项目结构搭建
- [x] ✅ llama.cpp 集成
- [x] ✅ 基础模型加载
- [x] ✅ 单次推理接口
- [x] ✅ 流式推理接口
- [x] ✅ 单元测试框架
- [x] ✅ 示例代码
- [x] ✅ API 文档

### 性能指标
- [ ] 模型加载时间 < 10s (7B模型)
- [ ] 首token延迟 < 200ms
- [ ] 吞吐量 > 30 tokens/s (单会话)
- [ ] 内存占用 < 8GB (7B模型)

### 质量指标
- [ ] 编译无警告
- [ ] 所有单元测试通过
- [ ] 代码覆盖率 > 70%
- [ ] 示例代码可运行
- [ ] CI/CD 流程通过

### 文档清单
- [ ] README.md (快速开始)
- [ ] API.md (API文档)
- [ ] DEVELOPMENT.md (开发指南)
- [ ] ARCHITECTURE.md (架构说明)
- [ ] CHANGELOG.md (变更日志)

---

## 风险和应对

### 风险1: llama.cpp 集成复杂
**应对**: 
- 提前阅读 llama.cpp 文档
- 参考 llama.cpp 示例代码
- 预留 1-2 天调试时间

### 风险2: 性能不达标
**应对**:
- 使用 mmap 减少内存占用
- 启用 GPU 加速 (如果可用)
- 优化采样算法
- 调整 batch size

### 风险3: 内存泄漏
**应对**:
- 使用 RAII 管理资源
- 使用 valgrind 检测泄漏
- 编写内存测试用例
- 代码审查

### 风险4: 时间不足
**应对**:
- 优先实现核心功能
- 简化非关键功能
- 延后文档完善
- 寻求团队支持

---

## 每日站会检查点

### 每日自检
- [ ] 今天的任务是否完成?
- [ ] 是否遇到阻塞问题?
- [ ] 是否需要调整计划?
- [ ] 代码是否提交?
- [ ] 测试是否通过?

### 每周回顾
- [ ] 本周目标是否达成?
- [ ] 代码质量如何?
- [ ] 遇到哪些问题?
- [ ] 下周计划是什么?

---

## 成功标准

### 最小成功标准 (Must Have)
- ✅ 可以加载 GGUF 模型
- ✅ 可以完成单次推理
- ✅ 可以完成流式推理
- ✅ 基础单元测试通过
- ✅ 示例代码可运行

### 期望成功标准 (Should Have)
- ✅ 性能指标达标
- ✅ 代码覆盖率 >70%
- ✅ 文档完善
- ✅ CI/CD 配置完成

### 超预期标准 (Nice to Have)
- ✅ 性能超出预期 20%+
- ✅ 代码覆盖率 >80%
- ✅ 支持多种模型格式
- ✅ 提供性能分析工具

---

## 下一步 (M2 预览)

M1 完成后,立即开始 M2 规划:

### M2 目标: 多模型管理
- 模型注册表
- 模型热切换
- 并发推理
- 资源管理

### M2 时间: 2-3周
- Week 1: 模型注册和管理
- Week 2: 并发推理支持
- Week 3: 资源管理和优化

---

## 附录: 工具和资源

### 开发工具
- **编译器**: GCC 10+ / Clang 12+
- **构建**: CMake 3.20+
- **测试**: Catch2
- **格式化**: clang-format
- **静态分析**: cppcheck, clang-tidy
- **内存检测**: valgrind, AddressSanitizer
- **性能分析**: perf, gprof

### 参考资源
- llama.cpp 官方文档
- llama.cpp 示例代码
- GGUF 格式规范
- C++20 标准文档

### 学习资源
- LLM 推理原理
- Transformer 架构
- 采样算法
- 内存优化技术

---

## 总结

这个 M1 路线图提供了:
1. ✅ **清晰的时间规划** (14天,每天8小时)
2. ✅ **详细的任务分解** (每半天一个里程碑)
3. ✅ **明确的交付标准** (功能+性能+质量)
4. ✅ **风险应对策略** (识别风险+应对方案)
5. ✅ **持续集成路径** (为M2-M5预留接口)

按照这个路线图执行,可以在2周内交付一个**可用、可测、可扩展**的基础推理引擎! 🚀
