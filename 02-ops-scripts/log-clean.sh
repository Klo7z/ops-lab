#!/usr/bin/env bash
set -euo pipefail
# 用途：清理目录里直属这一层、修改时间超过 N 天的 *.log 之类文件；默认只预览不删除
# 依赖：find、realpath、stat、rm（GNU coreutils）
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
  2  参数错误、目录不存在、校验失败、拒绝在根目录执行
示例:
  ./log-clean.sh /var/log
  ./log-clean.sh -d 30 /var/log
  ./log-clean.sh -p '*.txt' -d 3 --apply /tmp/logs
输出模板：
  dry-run 打印 [将删除] <路径>，并输出 共 N 个文件，预计释放 B 字节；--apply 打印 [已删除] <路径>，并输出 共 N 个文件，已释放 B 字节
说明：
  目录会被解析成真实绝对路径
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
#添加护栏：拒绝根目录
real_dir=$(realpath -e -- "$dir" 2>/dev/null) || {
    echo "错误：无法解析目录 '$dir' 的真实路径" >&2
    exit 2
}
if [[ "$real_dir" == "/" ]]; then
    echo "错误：拒绝在根目录 / 上执行" >&2
    exit 2
fi
#定位文件并逐条处理（dry-run/apply）
count=0
total=0
# 先验证 find 能不能正常跑
if ! find "$real_dir" -maxdepth 1 -type f -name "$pattern" -mtime +"$days" -print0 >/dev/null 2>&1; then
    echo "错误：find 执行失败" >&2
    exit 2
fi
#用 find -print0 + read -r -d '' 按 NUL 读取（文件名带空格或换行都安全）＋进程替换是为了不让 count、total 丢在子 shell 里
while IFS= read -r -d '' file; do
    if ! size=$(stat -c %s "$file" 2>/dev/null); then
        echo "错误：stat 失败：$file" >&2
        exit 2
    fi
    if [[ "$action" == "apply" ]]; then
        # apply 模式：先删，删成功才打印和累加
        if ! rm -f -- "$file"; then
            echo "错误：删除失败：$file" >&2
            exit 2
        fi
        echo "[已删除] $file"
    else
        # dry-run 模式：只打印，不删
        echo "[将删除] $file"
    fi
     # 两种模式都累加（dry-run 是"预计"，apply 是"已删"）
    count=$((count + 1))
    total=$((total + size))
done < <(find "$real_dir" -maxdepth 1 -type f -name "$pattern" -mtime +"$days" -print0)
# 汇总行：按 action 选词
if [[ "$action" == "apply" ]]; then
    echo "共 $count 个文件，已释放 $total 字节"
else
    echo "共 $count 个文件，预计释放 $total 字节"
fi
exit 0
