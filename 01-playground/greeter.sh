#!/usr/bin/env bash
set -euo pipefail
trap 'echo "脚本在第$LINENO行发生错误" >&2' ERR

#greeter.sh - 打招呼脚本
#用法: ./greeter.sh [名字1] [名字2] [名字3]
#退出码: 0=成功  2=参数超过3个

#校验参数
if [[ "$#" -gt 3 ]]; then
    echo "错误，最多只能传三个名字">&2
    exit 2
fi


#设置$1默认值为 赵（加引号，防止带空格的参数被拆分）
name="${1:-赵}"


# 动态拼接：有第2、3个名字才加上去
msg="Hello! $name"
[[ "$#" -ge 2 ]] && msg="$msg, ${2}"
[[ "$#" -ge 3 ]] && msg="$msg, ${3}"

echo "$msg"
