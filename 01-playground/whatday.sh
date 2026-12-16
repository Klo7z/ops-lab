#!/usr/bin/env bash

set -euo pipefail

# 用途：给数字 1-7 输出星期几，不给参数输出今天
# 依赖：date（coreutils，Linux 自带）
# 用法：./whatday.sh [1-7]
# 示例：./whatday.sh 3 → 星期三；./whatday.sh → 根据今天给出

usage() {
    cat << 'EOF'
用法: ./whatday.sh [1-7]

参数:
  1-7    星期几（1=星期一，7=星期日），不传则输出今天

选项:
  -h, --help    显示此帮助信息

示例:
  ./whatday.sh 3    → 星期三
  ./whatday.sh      → 星期六（今天）
EOF
}

#-h --help 显示用法输出stdout，退出码0
if [[ "${1:-}" == "-h" || "${1:-}" == "--help"  ]]; then
    usage
    exit 0
fi


#检测参数个数
if [[ "$#" -gt 1 ]]; then 
    echo "错误！参数只能为1个，当前参数个数为$#" >&2
    exit 2
fi


if [[ "$#" -eq 0 ]]; then
    day_sum=$(date +%u)
else
    day_sum="$1"
fi


case "$day_sum" in 
    1) echo "星期一" ;;
    2) echo "星期二" ;;
    3) echo "星期三" ;;
    4) echo "星期四" ;;
    5) echo "星期五" ;;
    6) echo "星期六" ;;
    7) echo "星期日" ;;
    *)
        echo "错误！无效的数字'$day_sum'，必须是1-7" >&2
        exit 2
        ;;
esac
 















	
