#!/usr/bin/env bash
set -euo pipefail
# 用途：清理目录里直属这一层、修改时间超过 N 天的 *.log 之类文件；默认只预览不删除
# 依赖：find、stat（GNU coreutils）
# 用法：./log-clean.sh [选项] <目录>
# 示例：./log-clean.sh /var/log
#       ./log-clean.sh -d 30 -p '*.log' /var/log
#       ./log-clean.sh -p '*.txt' --apply /tmp/logs
usage() {
    cat << 'EOF'
用法: ./log-clean.sh [选项] <目录>
选项:
  -d <天数>      保留最近 N 天的文件（默认 7；只接受 1-3650 的正整数）
  -p <模式>      文件名匹配模式（默认 *.log；只允许字母、数字、. * _ -，不能含 /）
                 注意：模式要带引号，如 -p '*.log'，否则 shell 会先展开
  -n, --dry-run  只预览不删除（默认行为）
  --apply        真正删除文件
  -h, --help     显示此帮助信息
退出码:
  0  成功
  2  参数错误、目录不存在、校验失败
示例:
  ./log-clean.sh /var/log
  ./log-clean.sh -d 30 /var/log
  ./log-clean.sh -p '*.txt' -d 3 --apply /tmp/logs
EOF
}
#设定默认值
days=7
pattern='*.log'
action=dry-run
# 重复选项检测标记
got_days=false
got_pattern=false
got_dry_run=false
got_apply=false
dir=""
dir_count=0
#参数解析
while [[ "$#" -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -d)
            if [[ "$#" -lt 2 ]]; then
                echo "错误：-d 选项缺少值" >&2
                exit 2
            fi
            if [[ "$got_days" == true ]]; then
                echo "错误：-d 选项重复给出" >&2
                exit 2
            fi
            days="$2"
            got_days=true
            shift 2 
            ;;
        -p)
            if [[ $# -lt 2 ]]; then
                echo "错误：-p 选项缺少值" >&2
                exit 2
            fi
            if [[ "$got_pattern" == true ]]; then
                echo "错误：-p 选项重复给出" >&2
                exit 2
            fi
            pattern="$2"
            got_pattern=true
            shift 2
            ;;
        -n|--dry-run)
            if [[ "$got_dry_run" == true ]]; then
                echo "错误：--dry-run 选项重复给出" >&2
                exit 2
            fi
            action=dry-run
            got_dry_run=true
            shift
            ;;
        --apply)
            if [[ "$got_apply" == true ]]; then
                echo "错误：--apply 选项重复给出" >&2
                exit 2
            fi
            action=apply
            got_apply=true
            shift
            ;;
        -*)
            echo "错误：未知选项 '$1'" >&2
            exit 2
            ;;
        *)
            dir_count=$((dir_count + 1))
            if [[ $dir_count -gt 1 ]]; then
                echo "错误：只能指定一个目录，当前给了 $dir_count 个" >&2
                exit 2
            fi
            dir="$1"
            shift
            ;;
    esac
done
            
# 校验：--dry-run 与 --apply 互斥
if [[ "$got_dry_run" == true && "$got_apply" == true ]]; then
    echo "错误：--dry-run 与 --apply 不能同时使用" >&2
    exit 2
fi
# 校验：天数是 1-3650 的正整数
if ! [[ "$days" =~ ^[1-9][0-9]*$ ]]; then
    echo "错误：天数 '$days' 非法，必须是 1-3650 的正整数" >&2
    exit 2
fi
if (( days < 1 || days > 3650 )); then
    echo "错误：天数 '$days' 超出范围，必须在 1-3650 之间" >&2
    exit 2
fi
# 校验：模式非空且只含允许字符
if [[ -z "$pattern" ]]; then
    echo "错误：文件模式不能为空" >&2
    exit 2
fi
if [[ ! "$pattern" =~ ^[A-Za-z0-9._*-]+$ ]]; then
    echo "错误：文件模式 '$pattern' 非法，只允许字母、数字、. * _ -" >&2
    exit 2
fi
# 校验：目录恰好一个且必须存在且是目录
if [[ $dir_count -eq 0 ]]; then
    echo "错误：必须指定一个目录" >&2
    usage >&2
    exit 2
fi
if [[ ! -d "$dir" ]]; then
    echo "错误：'$dir' 不存在或不是目录" >&2
    exit 2
fi
# 校验全过，输出固定 4 行
echo "目录:$dir"
echo "保留天数:$days"
echo "文件模式:$pattern"
echo "动作:$action"
