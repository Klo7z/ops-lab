#!/usr/bin/env bash

set -euo pipefail

# 用途：计算传入的所有整数参数的和
# 依赖：无外部依赖，纯 Bash 实现
# 用法：./sum.sh [整数1] [整数2] ... [整数N]
# 示例：./sum.sh 6 -1 输出 5


usage() {
    cat << 'EOF'
用法: ./sum.sh [整数1] [整数2] ... [整数N]

参数:
  整数N    要相加的整数，可以传任意多个

选项:
  -h, --help    显示此帮助信息

示例:
  ./sum.sh 1 2 3        → 6
  ./sum.sh 10 20        → 30
  ./sum.sh -5 5         → 0
EOF
}

if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then
    usage
    exit 0
fi

if [[ $# == 0 ]]; then
   usage >&2
    exit 2
fi

  
sum=0

#while + shift 消耗参数
while [[ $# -gt 0 ]]; do
# 校验参数：匹配 0 或 非0开头的整数（含负数）
if [[ ! "$1" =~ ^(-?[1-9][0-9]*|0)$ ]]; then
    echo "错误：参数 '$1' 不是有效的整数" >&2
    exit 2
fi

#进行累加
    sum=$((sum + $1))
    
    shift         #消耗参数

done


echo "$sum"























  
