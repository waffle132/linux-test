#!/bin/bash
mem=$(free -m | awk 'NR==2{printf "%.0f", $3*100/$2 }')
echo "-----------------------------------------"
echo "Memory Usage: $mem%"
if ((mem > 80)); then

    echo "当前内存使用率为 $mem%，超过80%，建议清理内存或增加内存容量。"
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
if ((cpu > 80)); then
    echo "当前CPU使用率为 $cpu%，超过80%，建议优化程序或增加CPU资源。"
else
    echo "CPU使用率正常。"
fi

disk=$(df -h / | awk 'NR==2{gsub(/%/,"");print $5}')
echo ""
echo "硬盘使用率: $disk%"
if ((disk > 80)); then
    echo "当前硬盘使用率为 $disk%，超过80%，建议清理磁盘空间或增加磁盘容量。"
else
    echo "硬盘使用率正常。"
fi