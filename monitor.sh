#!/bin/bash

# Linux Server Monitoring System

# Create report directory
mkdir -p "$HOME/linux-server-monitor/reports"

REPORT_DIR="$HOME/linux-server-monitor/reports"
REPORT_FILE="$REPORT_DIR/health_$(date +%F_%H-%M-%S).txt"

# Function to calculate CPU usage
get_cpu_usage() {
    first=$(awk '/^cpu / {
        idle = $5 + $6
        total = 0
        for (i = 2; i <= NF; i++) total += $i
        printf "%.0f %.0f", idle, total
        exit
    }' /proc/stat)

    sleep 1

    second=$(awk '/^cpu / {
        idle = $5 + $6
        total = 0
        for (i = 2; i <= NF; i++) total += $i
        printf "%.0f %.0f", idle, total
        exit
    }' /proc/stat)

    awk -v first="$first" -v second="$second" 'BEGIN {
        split(first, a, " ")
        split(second, b, " ")
        total_diff = b[2] - a[2]
        idle_diff = b[1] - a[1]

        if (total_diff <= 0)
            print "0.0"
        else
            printf "%.1f", 100 * (total_diff - idle_diff) / total_diff
    }'
}

# Collect CPU usage
CPU=$(get_cpu_usage)

# Collect memory usage
read -r TOTAL USED AVAILABLE < <(
    free -b | awk '/^Mem:/ {print $2, $3, $7}'
)

MEMORY=$(awk -v t="$TOTAL" -v a="$AVAILABLE" \
    'BEGIN {if(t>0) printf "%.1f", (t-a)/t*100; else print "0.0"}')

# Collect disk usage
read -r DISK FREE_DISK < <(
    df -P / | awk 'NR==2 {
        gsub("%","",$5);
        print $5, $4
    }'
)

# Collect uptime
UPTIME=$(uptime -p)

# Generate report
{
    echo "======================================"
    echo "       LINUX SERVER HEALTH REPORT"
    echo "======================================"

    echo "Date: $(date)"
    echo

    echo "CPU Usage: $CPU%"
    echo "Memory Usage: $MEMORY%"
    echo "Disk Usage: $DISK%"
    echo "Available Disk Space: $FREE_DISK KB"
    echo "System Uptime: $UPTIME"

    echo
    echo "--------------- STATUS ---------------"

    awk -v v="$CPU" 'BEGIN {
        print "CPU:", (v >= 80 ? "WARNING" : "OK")
    }'

    awk -v v="$MEMORY" 'BEGIN {
        print "Memory:", (v >= 80 ? "WARNING" : "OK")
    }'

    awk -v v="$DISK" 'BEGIN {
        print "Disk:", (v >= 80 ? "WARNING" : "OK")
    }'

    echo
    echo "------- TOP 5 CPU CONSUMING PROCESSES -------"

    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6

    echo
    echo "Report generated successfully."

} | tee "$REPORT_FILE"

echo
echo "Saved report: $REPORT_FILE"
