#!/usr/bin/env bash

set -euo pipefail

# 用途：整数四则运算（加、减、乘、除）
# 依赖：无外部依赖（纯 bash 内置）
# 用法：./calc.sh <数> <运算符> <数>
# 示例：./calc.sh 10 + 3 → 13；./calc.sh 3 '*' 4 → 12

usage() {
    cat << 'EOF'
用法: ./calc.sh <数> <运算符> <数>

参数:
  数      整数（支持负数，不允许前导零如 08）
  运算符  + - * / 四选一

注意:
  乘法 * 必须加引号，否则会被 shell 展开成文件名
  例：./calc.sh 3 '*' 4  或  ./calc.sh 3 "*" 4

选项:
  -h, --help    显示此帮助信息

示例:
  ./calc.sh 10 + 3    → 13
  ./calc.sh 10 - 3    → 7
  ./calc.sh 3 '*' 4   → 12
  ./calc.sh 7 / 2     → 3（整除，截断）
EOF
}

#整数校验
is_integer() {
    local var="$1"
    [[ "$var" =~ ^-?([1-9][0-9]*|0)$  ]]
}


#计算函数  echo传结果 return传状态
calc() {
    local num1="$1"
    local op="$2"
    local num2="$3"

    #除零检查
    if [[ "$2" == "/" && "$3" == "0" ]]; then
        echo "错误！除数不能为0" >&2
        return 1
    fi
    
    local result
    case "$op" in
        "+") result=$(( $num1 + $num2 )) ;;
        "-") result=$(( $num1 - $num2 )) ;;
        "*") result=$(( $num1 * $num2 )) ;;
        "/") result=$(( $num1 / $num2 )) ;;
        *) result=$(( $num1 + $num2 )) 
            echo "错误！不支持的运算符'$op'" >&2
            return 1
            ;;
    esac

    echo "$result"
    return 0
}



# -h/--help 显示用法到 stdout，退出码 0
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
fi


# 参数个数必须恰好 3 个  避免 set -u 报 unbound variable
if [[ "$#" -ne 3 ]]; then
    echo "错误：需要恰好 3 个参数，当前接收 $# 个" >&2
    usage >&2
    exit 2
fi

num1="$1"
op="$2"
num2="$3"

# 校验两个数都是整数
if ! is_integer "$num1"; then
    echo "错误：'$num1' 不是合法整数" >&2
    exit 2
fi

if ! is_integer "$num2"; then
    echo "错误：'$num2' 不是合法整数" >&2
    exit 2
fi

# 校验运算符
case "$op" in
    "+"|"-"|"*"|"/") ;;  # 合法，继续
    *)
        echo "错误：不支持的运算符 '$op'，必须是 + - * / 之一" >&2
        exit 2
        ;;
esac

# 调用 calc 函数，用 $? 接状态
result=$(calc "$num1" "$op" "$num2")
status=$?

if [[ "$status" -ne "0" ]]; then
    exit 2
fi

echo "$result"






























    
























