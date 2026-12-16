#!/usr/bin/env bash

set -euo pipefail

# 用途：报告指定路径的四个事实（存在/目录/普通文件/可读）及字节数
# 依赖：无依赖
# 用法：./file-info.sh <路径>
# 示例：./file-info.sh /etc/hosts  → 存在:是 是目录:否 是普通文件:是 可读:是 字节数:1234


usage() {
    cat << 'EOF'
用法: ./file-info.sh <路径>

参数:
  路径    要检查的文件或目录路径

选项:
  -h, --help    显示此帮助信息

输出格式:
  存在:是/否
  是目录:是/否
  是普通文件:是/否
  可读:是/否
  字节数:<数字> 或 -（目录时填 -）

示例:
  ./file-info.sh /etc/hosts
  ./file-info.sh /tmp
EOF
}

#-h --help 显示用法到stdout 退出码0
if [[  "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi



#参数个数固定为1
if [[ "$#" -eq 0 ]]; then
    usage >&2
    exit 2
fi


if [[ "$#" -gt 1 ]]; then
    echo "只接受一个参数！目前接收参数个数为$#" >&2
    exit 2
fi

#路径不存在 报错stderr 退出码2
if [[ ! -e "$1" ]]; then
    echo "错误：路径 '$1' 不存在" >&2
    exit 2
else
    echo "存在:是"
fi


# 存在时按固定格式输出 5 项

# 是目录
if [[ -d "$1" ]]; then
    echo "是目录:是"
else
    echo "是目录:否"
fi

# 是普通文件
if [[ -f "$1" ]]; then
    echo "是普通文件:是"
else
    echo "是普通文件:否"
fi

# 可读
if [[ -r "$1" ]]; then
    echo "可读:是"
else
    echo "可读:否"
fi



# 字节数：普通文件填数字，目录填 -
[[ -f "$1" ]] && echo "字节数:$(stat -c %s "$1")" || echo "字节数:-"  #stat -c %s 指定只输出字节数




































