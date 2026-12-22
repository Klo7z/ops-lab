#!/usr/bin/env bash
set -euo pipefail
# 用途：读一个每行 姓名 分数 的文件，按分数从高到低输出前 N 名并给出平均分
# 依赖：awk, sort, head
# 用法：./score-rank.sh [-n N] <文件>
# 示例：./score-rank.sh -n 3 scores.txt
# 退出码：0=正常  2=参数错误/文件不存在/路径是目录/数据不合法/无有效数据
TOP_N=3
FILE=""
usage() {
    echo "用法: score-rank.sh [-n N] <文件>"
    echo "按分数从高到低输出前 N 名并给出平均分（默认 3）"
    echo "选项:"
    echo "  -n N   输出前 N 名，N 为 1-100 的正整数（默认 3）"
    echo "  -h     显示本帮助"
}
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
# 1. 全量校验并提取纯数据行（姓名 分数）
# 2. 排序并截取前 N
# 3. 补名次
# 4. 单独计算并输出平均分
# 临时关闭 set -e，防止管道报错直接中断脚本，以便手动捕获 PIPESTATUS
set +e
awk '
    NF == 0 { next }
    NF != 2 {
        print "错误: 第 " NR " 行格式不合法（必须恰好两列）" > "/dev/stderr"
        bad = 1
        exit 2
    }
    $2 !~ /^(0|[1-9][0-9]*)$/ {
        print "错误: 第 " NR " 行分数不合法（必须是 0-100 的整数，不能有前导零）" > "/dev/stderr"
        bad = 1
        exit 2
    }
    $2 > 100 {
        print "错误: 第 " NR " 行分数越界（必须是 0-100 的整数）" > "/dev/stderr"
        bad = 1
        exit 2
    }
    {
        # 先存进数组，全量校验通过后再输出，保证出错时 stdout 为空
        idx++
        names[idx] = $1
        scores[idx] = $2
    }
    END {
        # 如果中途出错，直接退出，不执行下面的打印
        if (bad) exit 2
        
        if (idx == 0) {
            print "错误: 无有效数据" > "/dev/stderr"
            exit 2
        }
        # 按文件顺序输出，保证同分时的稳定性
        for (i = 1; i <= idx; i++) {
            print names[i], scores[i]
        }
    }
' "$FILE" | sort -s -k2,2nr | head -n "$TOP_N" | awk '{ print NR, $0 }'
# 立刻捕获管道中各个命令的真实退出码
pipe_statuses=("${PIPESTATUS[@]}")
set -e
# 精确处理退出码：
# pipe_statuses[0] 是校验 awk 的状态，如果是 2 说明数据不合法，直接 exit 2
# pipe_statuses[2] 是 head 的状态，如果是 141 (SIGPIPE) 是因为 head 读够了提前退出，视为正常
if [ "${pipe_statuses[0]}" -eq 2 ]; then
    exit 2
fi
# 如果 head 因为 SIGPIPE 退出（141），这是预期行为，放行
# 如果其他环节出现非 0 且非 141 的错误，原样退出
for status in "${pipe_statuses[@]}"; do
    if [ "$status" -ne 0 ] && [ "$status" -ne 141 ]; then
        exit "$status"
    fi
done
# 单独计算平均分（此时文件已确认全量合法）
awk '
    NF == 0 { next }
    {
        sum += $2
        count++
    }
    END {
        printf "平均分:%.1f\n", sum / count
    }
' "$FILE"
exit 0
