#!/bin/bash
mem_threshold=10
cpu_threshold=10
disk_threshold=10
source ./environment


LOG_FILE="./var/log/monitor.log"
mkdir -p "$(dirname "$LOG_FILE")"
log() {
    local level="$1"
    local message="$2"
    local now
    now=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$now] [$level] $message" >> "$LOG_FILE"
}



send_dingding() {
    local message="$1"
    local now
    local http_code
    now=$(date +"%Y-%m-%d %H:%M:%S")
    echo "[$now] $message"
    http_code=$(curl -s  -o /dev/null  -w "%{http_code}" -X POST "$DINGTALK_WEBHOOK" \
        -H 'Content-Type: application/json' \
        -d "{
            \"msgtype\": \"text\",
            \"text\": {
                \"content\": \"$message\"
            }
        }"
)
    if [ "$http_code" = "200" ];then
        log INFO "钉钉消息发送成功: $message"
    else
        log ERROR "钉钉消息发送失败，HTTP状态码: $http_code"
    fi
        
        
}
mem=$(free -m | awk 'NR==2{printf "%.0f", $3*100/$2 }')
echo "-----------------------------------------"
echo "Memory Usage: $mem%"
if ((mem > mem_threshold)); then
    log WARN "内存使用率过高: $mem%，超过阈值${mem_threshold}%"
    send_dingding "当前内存使用率为 $mem%，超过${mem_threshold}%，建议清理内存或增加内存容量。"
else
    echo "内存使用率正常。"
fi

read -r _ user nice system idle _ <<< "$(grep '^cpu ' /proc/stat)" #将读取到的数据分配给变量
prev_active=$((user + nice + system))
prev_idle=$idle

sleep 1

read -r _ user nice system idle _ <<< "$(grep '^cpu ' /proc/stat)"
curr_active=$((user + nice + system))
curr_idle=$idle

# 增量 / 增量 = 瞬时使用率
active_diff=$((curr_active - prev_active))                #增加的活动时间
idle_diff=$((curr_idle - prev_idle))                    #增加的空闲时间
total_diff=$((active_diff + idle_diff))                 #增加的总时间

cpu=$(awk -v a="$active_diff" -v t="$total_diff" 'BEGIN {printf "%.0f", (t > 0) ? a * 100 / t : 0}')  #进行计算，避免除以零的情况
echo ""     
echo "CPU Usage: $cpu%"
if ((cpu > cpu_threshold)); then
    log WARN "CPU使用率过高: $cpu%，超过阈值${cpu_threshold}%"
    send_dingding "当前CPU使用率为 $cpu%，超过${cpu_threshold}%，建议优化程序或增加CPU资源。"
 
else
    echo "CPU使用率正常。"
fi

disk=$(df -h / | awk 'NR==2{gsub(/%/,"");print $5}')
echo ""
echo "硬盘使用率: $disk%"
if ((disk > disk_threshold)); then
    log WARN "硬盘使用率过高: $disk%，超过阈值${disk_threshold}%"
    send_dingding "当前硬盘使用率为 $disk%，超过${disk_threshold}%，建议清理磁盘空间或增加磁盘容量。"
else
    echo "硬盘使用率正常。"
fi