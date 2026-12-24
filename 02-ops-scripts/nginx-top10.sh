#!/usr/bin/env bash
set -euo pipefail
# 用途：统计 nginx 访问日志里出现次数最多的 TOP N（维度：客户端 IP 或请求路径）
# 依赖：awk, sort, head
# 用法：./nginx-top10.sh [选项] <访问日志文件>
# 示例：./nginx-top10.sh -n 5 -k ip /var/log/nginx/access.log
TOP_N=10
KIND="ip"
FILE=""
usage() {
    cat << 'EOF'
用法: ./nginx-top10.sh [选项] <访问日志文件>
选项:
  -n <N>      输出前 N 名，默认 10；只接受 1-100 的正整数
  -k <维度>   统计维度：ip（默认）或 url；只接受小写 ip / url
  -h, --help  显示本帮助
示例:
  ./nginx-top10.sh /var/log/nginx/access.log
  ./nginx-top10.sh -n 5 -k ip /var/log/nginx/access.log
EOF
}
die() {
    echo "错误: $1" >&2
    exit 2
}
got_n=0
got_k=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -n)
            if [[ $# -lt 2 ]]; then
                die "-n 需要一个数值参数"
            fi
            if [[ "$2" == -* ]]; then
                die "-n 需要一个数值参数"
            fi
            if [[ "$got_n" -eq 1 ]]; then
                die "重复指定 -n 选项"
            fi
            if ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
                die "-n 参数必须为 1-100 的正整数，收到: '$2'"
            fi
            if (( $2 < 1 || $2 > 100 )); then
                die "-n 参数必须在 1-100 之间，收到: $2"
            fi
            TOP_N=$2
            got_n=1
            shift 2
            ;;
        -k)
            if [[ $# -lt 2 ]]; then
                die "-k 需要一个维度参数"
            fi
            if [[ "$2" == -* ]]; then
                die "-k 需要一个维度参数"
            fi
            if [[ "$got_k" -eq 1 ]]; then
                die "重复指定 -k 选项"
            fi
            if [[ "$2" != "ip" && "$2" != "url" ]]; then
                die "-k 维度必须是 ip 或 url，收到: '$2'"
            fi
            KIND=$2
            got_k=1
            shift 2
            ;;
        -*)
            die "未知选项: $1"
            ;;
        *)
            if [[ -n "$FILE" ]]; then
                die "只接受一个文件参数，多余: $1"
            fi
            FILE=$1
            shift
            ;;
    esac
done
if [[ -z "$FILE" ]]; then
    echo "错误: 缺少文件参数" >&2
    usage >&2
    exit 2
fi
if [[ ! -e "$FILE" ]]; then
    die "文件不存在: $FILE"
fi
if [[ -d "$FILE" ]]; then
    die "路径是目录，不是文件: $FILE"
fi
if [[ ! -r "$FILE" ]]; then
    die "文件不可读: $FILE"
fi
# 统计 IP 或 URL 出现次数并输出 TOP N
# 1. awk 提取第 1 列（IP）或第 7 列（URL）并用关联数组计数
# 2. sort 按次数降序（-k2,2nr），次数相同按 IP/URL 升序（-k1,1）
# 3. head 截取前 N 名
# 4. awk 补上名次列
set +e
awk -v kind="$KIND" '
    NF == 0 { next }  # 跳过空行
    {
        if (kind == "ip") {
            # 取第 1 个空白分隔字段作为 IP
            key = $1
        } else if (kind == "url") {
            # 取第 7 列作为 URL，并去掉 ? 及其后的查询串
            if (NF < 7) next  # 短行跳过
            key = $7
            sub(/\?.*/, "", key)  # 去掉查询串
        }
        # 用关联数组计数
        count[key]++
    }
    END {
        # 遍历关联数组，输出 "key 次数"
        for (k in count) {
            print k, count[k]
        }
    }
' "$FILE" | sort -k2,2nr -k1,1 | head -n "$TOP_N" | awk '{ print NR, $0 }'
# 立刻捕获管道中各个命令的真实退出码
pipe_statuses=("${PIPESTATUS[@]}")
set -e
# 精确处理退出码：
# 如果 head 因为 SIGPIPE 退出（141），这是预期行为，放行
# 如果其他环节出现非 0 且非 141 的错误，原样退出
for status in "${pipe_statuses[@]}"; do
    if [ "$status" -ne 0 ] && [ "$status" -ne 141 ]; then
        exit "$status"
    fi
done
exit 0
