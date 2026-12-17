#!/usr/bin/env bash
set -euo pipefail
# 用途：统计指定目录直属这一层里某类文件的数量与总字节数
# 依赖：find、wc（GNU coreutils）
# 用法：./count-files.sh <目录> <扩展名>
# 示例：./count-files.sh /tmp sh  → 统计 /tmp 下所有 .sh 文件
usage() {
    cat << 'EOF'
用法: ./count-files.sh <目录> <扩展名>
参数:
  目录     要统计的目录路径（必须存在且是目录）
  扩展名   文件扩展名，不带点（如 sh、log、txt）
选项:
  -h, --help    显示此帮助信息
示例:
  ./count-files.sh /tmp sh      → 统计 /tmp 下所有 .sh 文件
  ./count-files.sh ~/lab txt    → 统计 ~/lab 下所有 .txt 文件
EOF
}
# -h/--help 显示用法到 stdout，退出码 0
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi
if [[ "$#" -ne 2 ]]; then
    echo "错误！需要恰好两个参数，当前接收$#个" >&2
    exit 2
fi
dir="$1"
ext="$2"
# 校验目录：必须存在且是目录
if [[ ! -d "$dir" ]]; then
    echo "错误：'$dir' 不存在或不是目录" >&2
    exit 2
fi
# 校验扩展名：非空、只含字母数字
if [[ -z "$ext" ]]; then
    echo "错误：扩展名不能为空" >&2
    exit 2
fi
if [[ ! "$ext" =~ ^[a-zA-Z0-9]+$ ]]; then
    echo "错误：扩展名 '$ext' 非法，只允许字母和数字（不带点）" >&2
    exit 2
fi
# 统计文件数量
if ! count=$(find "$dir" -maxdepth 1 -type f -name "*.$ext" -print | wc -l); then
    echo "错误：统计 '$dir' 下 *.$ext 文件数量失败" >&2
    exit 2
fi
#统计字节数     #-exec wc -c {} + 在零匹配时根本不执行，输出为空,所以取最后一行第一列，空则补 0； \;启多个进程开销大，故用+结尾
if ! bytes=$(find "$dir" -maxdepth 1 -type f -name "*.$ext" -exec wc -c {} + | tail -n 1 | awk '{print $1}'); then
    echo "错误：统计 '$dir' 下 *.$ext 文件字节数失败" >&2
    exit 2
fi
# 如果 bytes 为空（零匹配时 wc 没执行），补 0
if [[ -z "$bytes" ]]; then
    bytes=0
fi
# 输出固定两行到 stdout
echo "数量:$count"
echo "字节:$bytes"
