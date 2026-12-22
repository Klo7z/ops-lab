#!/usr/bin/env bash
set -euo pipefail
# 用途：统计文本文件中每个词的出现次数，输出次数最多的前 N 个
# 依赖：awk, sort, head
# 用法：./word-count.sh [-n N] <文件>
# 示例：./word-count.sh -n 3 words.txt  →  apple 3 / banana 2 / cherry 1
# 退出码：0=正常（含空文件/无词）  2=参数错误/文件不存在/路径是目录
TOP_N=5
FILE=""
usage() {
    echo "用法: word-count.sh [-n N] <文件>"
    echo "统计文件中每个词的出现次数，输出次数最多的前 N 个（默认 5）"
    echo "选项:"
    echo "  -n N   输出前 N 个词，N 为 1-100 的正整数（默认 5）"
    echo "  -h     显示本帮助"
}
# 校验 N 为 1-100 的正整数：先正则挡前导零和非数字，再做数值范围判断
validate_top_n() {
    local val=$1
    if ! [[ "$val" =~ ^[1-9][0-9]*$ ]]; then
        echo "错误: -n 参数必须为 1-100 的正整数，收到: '$val'" >&2
        return 1
    fi
    if [ "$val" -lt 1 ] || [ "$val" -gt 100 ]; then
        echo "错误: -n 参数必须在 1-100 之间，收到: $val" >&2
        return 1
    fi
    return 0
}
# 参数解析
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -n)
            if [ $# -lt 2 ] || [ "${2#-}" != "$2" ]; then
                echo "错误: -n 需要一个数值参数" >&2
                usage >&2
                exit 2
            fi
            TOP_N=$2
            validate_top_n "$TOP_N" || { usage >&2; exit 2; }
            shift 2
            ;;
        -*)
            echo "错误: 未知选项 $1" >&2
            usage >&2
            exit 2
            ;;
        *)
            if [ -n "$FILE" ]; then
                echo "错误: 只接受一个文件参数，多余: $1" >&2
                usage >&2
                exit 2
            fi
            FILE=$1
            shift
            ;;
    esac
done
if [ -z "$FILE" ]; then
    echo "错误: 缺少文件参数" >&2
    usage >&2
    exit 2
fi
# 文件校验
if [ ! -e "$FILE" ]; then
    echo "错误: 文件不存在: $FILE" >&2
    exit 2
fi
if [ -d "$FILE" ]; then
    echo "错误: 路径是目录，不是文件: $FILE" >&2
    exit 2
fi
if [ ! -r "$FILE" ]; then
    echo "错误: 文件不可读: $FILE" >&2
    exit 2
fi
# 统计与输出：awk 关联数组计数 -> sort 数值降序+字典序升序 -> head 截取前 N
awk '{
    for (i = 1; i <= NF; i++) {
        cnt[$i]++
    }
}
END {
    for (w in cnt) {
        printf "%s %d\n", w, cnt[w]
    }
}' "$FILE" | sort -k2,2nr -k1,1 | head -n "$TOP_N"
exit 0
