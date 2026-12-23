#!/usr/bin/env bash
set -euo pipefail
# 用途：统计 nginx 访问日志里出现次数最多的 TOP N（维度：客户端 IP 或请求路径）
# 依赖：awk, sort, head
# 用法：./nginx-top10.sh [选项] <访问日志文件>
# 示例：./nginx-top10.sh -n 5 -k url /var/log/nginx/access.log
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
  ./nginx-top10.sh -n 5 -k url /var/log/nginx/access.log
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
# 临时占位输出，第 2 步换成真统计
echo "日志:$FILE"
echo "维度:$KIND"
echo "条数:$TOP_N"
exit 0
