FROM alpine:3.18

# 安装基础开发工具
RUN apk add --no-cache \
    git \
    gcc g++ make \
    cmake \
    wget \
    curl \
    bash \
    vim

# 创建工作目录
WORKDIR /workspace

# 默认启动 bash
CMD ["/bin/bash"]