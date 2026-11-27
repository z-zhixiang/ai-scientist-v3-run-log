#!/bin/bash
# 本机（macOS + colima）跑 AI Scientist v3 的 circpack 示例。用法: ./run_circpack.sh [额外 hydra 覆盖参数...]
# 踩坑修复都在这里：docker 套接字、临时目录、DNS、重试次数、模型名。
set -euo pipefail
cd "$(dirname "$0")"

export DOCKER_HOST="unix://$HOME/.colima/default/docker.sock"
export AGENTIC_TEMP_ROOT="$HOME/tmp/agsci-scratch"
mkdir -p "$AGENTIC_TEMP_ROOT"

# colima 没起就起（走 Clash 代理下镜像）；重启后 VM 的 resolv.conf 会丢，每次都补写
if ! docker info >/dev/null 2>&1; then
  HTTP_PROXY=http://127.0.0.1:7897 HTTPS_PROXY=http://127.0.0.1:7897 NO_PROXY=localhost,127.0.0.1 \
    colima start --cpu 4 --memory 8 --disk 60
fi
colima ssh -- sudo sh -c 'printf "nameserver 223.5.5.5\nnameserver 119.29.29.29\n" > /etc/resolv.conf' >/dev/null

exec .venv/bin/agsci run examples/circpack \
  agent.model=anthropic-ccmax/claude-sonnet-5-5 \
  investigation.execution.max_idea_cycles=2 \
  investigation.execution.max_idea_generation_attempts=8 \
  ablations.execution.num_replications=1 \
  ablations.execution.max_evals_per_variant=2 \
  posthoc.execution.max_selected_analyses=1 \
  "$@"
