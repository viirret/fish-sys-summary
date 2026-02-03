#!/usr/bin/fish

function print_header -a title
    set_color cyan
    echo "╔"(string repeat -n 78 "═")"╗"
    echo "║ "(set_color brcyan)$title(set_color cyan)" "(string repeat -n (math 78 - (string length $title) - 2) " ")" ║"
    echo "╚"(string repeat -n 78 "═")"╝"
    set_color normal
end

function print_section -a label value
    printf "%s%-20s%s %s%s\n" (set_color yellow) $label (set_color white) "→" (set_color green) $value
end

function print_bar -a label percentage color
    set -l width 40
    set -l filled (math "floor($percentage * $width / 100)")
    set -l empty (math "$width - $filled")

    printf "%s%-15s%s [" (set_color yellow) $label (set_color white)
    printf "%s" (set_color $color)
    string repeat -n $filled "█"
    string repeat -n $empty " "
    printf "%s] %3d%%\n" (set_color white) $percentage
end

function get_memory_usage
    if command -q free
        set -l mem_info (free -b | grep '^Mem:')
        set -l total (echo $mem_info | awk '{print $2}')
        set -l used (echo $mem_info | awk '{print $3}')
        set -l percentage (math "floor($used * 100 / $total)")
        echo $percentage
    else
        echo 0
    end
end

function get_disk_usage
    if command -q df
        set -l usage (df -h / | tail -1 | awk '{print $5}' | tr -d '%')
        echo $usage
    else
        echo 0
    end
end

function get_cpu_load
    if test -f /proc/loadavg
        set -l load (cat /proc/loadavg | cut -d' ' -f1)
        echo $load
    else if command -q uptime
        set -l load (uptime | grep -o '[0-9]\+\.[0-9]\+' | head -1)
        echo $load
    else
        echo "N/A"
    end
end

function get_battery_status
    if test -d /sys/class/power_supply
        set -l battery_path (find /sys/class/power_supply -maxdepth 1 -name "BAT*" 2>/dev/null | head -1)
        if test -n "$battery_path"
            if test -f $battery_path/capacity
                set -l capacity (cat $battery_path/capacity)
                if test -f $battery_path/status
                    set -l status (cat $battery_path/status)
                    echo "$capacity% ($status)"
                else
                    echo "$capacity%"
                end
                return 0
            end
        end
    end
    return 1
end


function get_temperature
    if test -f /sys/class/thermal/thermal_zone0/temp
        set -l temp (cat /sys/class/thermal/thermal_zone0/temp)
        set -l temp_c (math "$temp / 1000")
        echo "$temp_c°C"
    else if command -q sensors
        set -l temp (sensors 2>/dev/null | grep 'Core 0' | awk '{print $3}' | tr -d '+°C')
        echo "$temp°C"
    else
        echo "N/A"
    end
end

function get_fish_version
    fish --version | string split ' ' | tail -n +2 | string join ' '
end

clear
print_header "🐟 Fish System Information"

echo
set_color yellow
echo "SYSTEM INFORMATION"
set_color normal
echo (string repeat -n 40 "─")

set_color magenta
echo "🐠 Hostname: "(set_color green)(hostname)
set_color magenta
echo "🐡 OS: "(set_color green)(uname -sr)
set_color magenta
echo "🐟 Kernel: "(set_color green)(uname -r)
set_color magenta
echo "🐠 Architecture: "(set_color green)(uname -m)
set_color magenta
echo "🐡 Uptime: "(set_color green)(uptime -p 2>/dev/null | sed 's/^up //' || echo "Unknown")
set_color magenta
echo "🐟 Fish: "(set_color green)(get_fish_version)

echo
set_color yellow
echo "HARDWARE INFORMATION"
set_color normal
echo (string repeat -n 40 "─")

if command -q lscpu
    set_color magenta
    echo "🐠 CPU: "(set_color green)(lscpu | grep "Model name" | cut -d: -f2 | string trim)
    set_color magenta
    echo "🐡 Cores: "(set_color green)(lscpu | grep "^CPU(s):" | cut -d: -f2 | string trim)
else if test -f /proc/cpuinfo
    set_color magenta
    echo "🐠 CPU: "(set_color green)(grep "model name" /proc/cpuinfo | head -1 | cut -d: -f2 | string trim)
    set_color magenta
    echo "🐡 Cores: "(set_color green)(grep -c "^processor" /proc/cpuinfo)
end

set_color magenta
echo "🐟 Temperature: "(set_color green)(get_temperature)

echo
set_color yellow
echo "RESOURCE USAGE"
set_color normal
echo (string repeat -n 40 "─")

set -l mem_percent (get_memory_usage)
echo -n (set_color magenta)"🐠 Memory: "(set_color green)
echo "$mem_percent%"

set -l disk_percent (get_disk_usage)
echo -n (set_color magenta)"🐡 Disk: "(set_color green)
echo "$disk_percent%"

set -l cpu_load (get_cpu_load)
echo -n (set_color magenta)"🐟 CPU Load: "(set_color green)
echo $cpu_load

echo
set_color yellow
echo "NETWORK"
set_color normal
echo (string repeat -n 40 "─")

set_color magenta
echo -n "🐠 IP Address: "
set_color green
if command -q ip
    set -l ip (ip route get 1 2>/dev/null | awk '{print $7; exit}' || ip addr show | grep -oP 'inet \K[\d.]+' | head -1)
    echo $ip
else if command -q ifconfig
    set -l ip (ifconfig 2>/dev/null | grep -o 'inet [0-9.]*' | grep -v '127.0.0.1' | head -1 | cut -d' ' -f2)
    echo $ip
else
    echo "N/A"
end

if get_battery_status > /dev/null
    set -l battery (get_battery_status)
    set_color magenta
    echo "🐟 Battery: "(set_color green)$battery
end

echo
print_header "🐟 System check completed at "(date "+%H:%M:%S")
echo

set_color normal
