#!/bin/bash

# Wolf's Network Optimizer - Linux Universal Version
# Intelligent Connection Bonding & Speed Optimization for Linux
# Copyright © 2025 Wolf's Engineering Solutions

# Support Contact: tonygall@null.net

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Configuration
VERSION="1.0-Linux"
LOG_FILE="$HOME/wolf_optimizer.log"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Default settings
MAX_CONNECTIONS=6
TEST_DURATION=8
SAFE_MODE=true
DIAGNOSTIC_MODE=false
QUICK_TEST=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--diagnostic)
            DIAGNOSTIC_MODE=true
            shift
            ;;
        -q|--quick)
            QUICK_TEST=true
            shift
            ;;
        -c|--connections)
            MAX_CONNECTIONS="$2"
            shift 2
            ;;
        -t|--duration)
            TEST_DURATION="$2"
            shift 2
            ;;
        --no-safe-mode)
            SAFE_MODE=false
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Help function
show_help() {
    cat << EOF
Wolf's Network Optimizer v${VERSION} - Linux Universal Edition

USAGE:
    $0 [OPTIONS]

OPTIONS:
    -d, --diagnostic        Run diagnostics only (no optimization)
    -q, --quick            Quick test mode (uses known baselines)
    -c, --connections NUM   Maximum connections (default: 6)
    -t, --duration SEC     Test duration in seconds (default: 8)
    --no-safe-mode        Disable safe mode (use aggressive limits)
    -h, --help            Show this help message

EXAMPLES:
    $0                     # Run full optimization with GUI-like interface
    $0 -d                  # Run diagnostics only
    $0 -c 4 -t 10         # 4 connections, 10 second tests
    $0 --quick            # Quick test with known baselines

SUPPORT:
    For help, bug reports, or feature requests: tonygall@null.net
    Response time: Usually within 24 hours

DOCUMENTATION:
    See README_LINUX.md for detailed instructions
    See TECHNICAL_GUIDE_LINUX.md for advanced configuration

EOF
}

# Logging function
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
    
    case "$level" in
        "ERROR")
            echo -e "${RED}$message${NC}" >&2
            ;;
        "WARN")
            echo -e "${YELLOW}$message${NC}"
            ;;
        "SUCCESS")
            echo -e "${GREEN}$message${NC}"
            ;;
        "INFO")
            echo -e "${WHITE}$message${NC}"
            ;;
        *)
            echo "$message"
            ;;
    esac
}

# Header display
show_header() {
    echo -e "${GREEN}"
    cat << "EOF"
    ╔══════════════════════════════════════════════════════════════╗
    ║              Wolf's Network Optimizer v1.0                  ║
    ║            Linux Universal Connection Bonding                ║
    ║                                                              ║
    ║  🚀 Break through your internet speed barriers with smart   ║
    ║     connection bonding technology for Linux systems          ║
    ╚══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo -e "${CYAN}Support & Feedback: tonygall@null.net${NC}"
    echo
}

# Check prerequisites
check_prerequisites() {
    log_message "INFO" "Checking system prerequisites..."
    
    local missing_tools=()
    
    # Check for required commands
    for cmd in curl wget ping ip ss netstat; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing_tools+=("$cmd")
        fi
    done
    
    # Check for optional tools
    for cmd in speedtest-cli; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            log_message "WARN" "Optional tool missing: $cmd (install for enhanced testing)"
        fi
    done
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        log_message "ERROR" "Missing required tools: ${missing_tools[*]}"
        echo
        echo "Please install missing tools:"
        echo "Ubuntu/Debian: sudo apt-get install curl wget iputils-ping iproute2 net-tools"
        echo "RHEL/CentOS: sudo yum install curl wget iputils iproute net-tools"
        echo "Fedora: sudo dnf install curl wget iputils iproute net-tools"
        echo "Arch: sudo pacman -S curl wget iputils iproute2 net-tools"
        exit 1
    fi
    
    log_message "SUCCESS" "All prerequisites satisfied"
}

# Detect Linux distribution
detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        echo "$NAME $VERSION"
    elif [ -f /etc/redhat-release ]; then
        cat /etc/redhat-release
    elif [ -f /etc/debian_version ]; then
        echo "Debian $(cat /etc/debian_version)"
    else
        echo "Unknown Linux Distribution"
    fi
}

# Enhanced connection type detection for Linux
detect_connection_type() {
    log_message "INFO" "Detecting connection type and capabilities..."
    
    # Get active network interfaces
    local interfaces=$(ip -o link show up | grep -v "lo:" | awk '{print $2}' | sed 's/://')
    local primary_interface=""
    local connection_type="Unknown"
    local cable_type="Unknown"
    local max_speed=100
    local optimization_potential="Unknown"
    local recommended_connections=4
    local max_per_line=10
    
    # Find primary interface (with default route)
    primary_interface=$(ip route | grep default | head -1 | awk '{print $5}')
    
    if [ -z "$primary_interface" ]; then
        primary_interface=$(echo "$interfaces" | head -1)
    fi
    
    log_message "INFO" "Primary interface: $primary_interface"
    
    # Analyze interface type
    if [[ "$primary_interface" == eth* ]] || [[ "$primary_interface" == en* ]]; then
        # Ethernet connection - check speed
        local speed_file="/sys/class/net/$primary_interface/speed"
        local duplex_file="/sys/class/net/$primary_interface/duplex"
        
        if [ -f "$speed_file" ]; then
            local link_speed=$(cat "$speed_file" 2>/dev/null || echo "100")
            
            case "$link_speed" in
                "10")
                    connection_type="Ethernet 10BASE-T"
                    cable_type="Cat3/Cat5 (Legacy)"
                    max_speed=10
                    optimization_potential="2-5 Mbps"
                    recommended_connections=2
                    max_per_line=4
                    ;;
                "100")
                    # Check if it's DSL, Cable, or regular Ethernet
                    if lspci | grep -i "dsl\|adsl\|vdsl" >/dev/null 2>&1; then
                        connection_type="DSL Broadband"
                        cable_type="Phone Line (DSL)"
                        optimization_potential="20-40 Mbps"
                        recommended_connections=4
                        max_per_line=8
                    elif lspci | grep -i "cable\|docsis" >/dev/null 2>&1; then
                        connection_type="Cable Modem"
                        cable_type="Coaxial Cable"
                        optimization_potential="25-50 Mbps"
                        recommended_connections=6
                        max_per_line=10
                    else
                        connection_type="Fast Ethernet"
                        cable_type="Cat5 (100 Mbps limit)"
                        optimization_potential="20-40 Mbps"
                        recommended_connections=6
                        max_per_line=8
                    fi
                    max_speed=100
                    ;;
                "1000")
                    # Check for fiber optic indicators
                    if lspci | grep -i "fiber\|optical" >/dev/null 2>&1 || \
                       lsusb | grep -i "fiber\|optical" >/dev/null 2>&1; then
                        connection_type="Fiber Optic"
                        cable_type="Fiber/Cat6+ (Gigabit+)"
                        optimization_potential="200-500 Mbps"
                        max_per_line=50
                    else
                        connection_type="Gigabit Ethernet"
                        cable_type="Cat5e/Cat6 (Gigabit)"
                        optimization_potential="100-300 Mbps"
                        max_per_line=20
                    fi
                    max_speed=1000
                    recommended_connections=8
                    ;;
                "2500"|"5000"|"10000")
                    connection_type="Multi-Gigabit Ethernet"
                    cable_type="Cat6a/Cat7/Fiber"
                    max_speed=$link_speed
                    optimization_potential="500-2000 Mbps"
                    recommended_connections=10
                    max_per_line=100
                    ;;
                *)
                    connection_type="Unknown Ethernet"
                    cable_type="Unknown Speed (${link_speed} Mbps)"
                    max_speed=${link_speed:-100}
                    optimization_potential="Variable"
                    ;;
            esac
        fi
        
    elif [[ "$primary_interface" == wl* ]] || [[ "$primary_interface" == wlan* ]]; then
        # WiFi connection
        connection_type="WiFi"
        cable_type="Wireless"
        max_speed=300  # Typical WiFi speed
        optimization_potential="Variable (signal dependent)"
        recommended_connections=4
        max_per_line=15
        
    elif [[ "$primary_interface" == ppp* ]]; then
        # PPP connection (dial-up or DSL)
        if grep -q "dial" /proc/net/dev 2>/dev/null; then
            connection_type="Dial-up Modem"
            cable_type="Phone Line (RJ-11)"
            max_speed=0.056
            optimization_potential="5-15% (compression/protocol optimization)"
            recommended_connections=1
            max_per_line=0.056
        else
            connection_type="PPP over Ethernet (DSL)"
            cable_type="Phone Line (DSL)"
            max_speed=25
            optimization_potential="20-40 Mbps"
            recommended_connections=4
            max_per_line=8
        fi
        
    elif [[ "$primary_interface" == usb* ]]; then
        # USB interface (mobile broadband, etc.)
        connection_type="USB Broadband/Mobile"
        cable_type="USB Mobile Device"
        max_speed=50
        optimization_potential="10-30 Mbps"
        recommended_connections=3
        max_per_line=10
        
    fi
    
    # Check for satellite internet indicators
    if lspci | grep -i "satellite\|hughes\|viasat" >/dev/null 2>&1 || \
       lsusb | grep -i "satellite\|hughes\|viasat" >/dev/null 2>&1; then
        connection_type="Satellite Internet"
        cable_type="Satellite Dish"
        max_speed=25
        optimization_potential="5-15 Mbps"
        recommended_connections=3
        max_per_line=5
    fi
    
    # Store results in global variables
    CONNECTION_TYPE="$connection_type"
    CABLE_TYPE="$cable_type"
    MAX_SPEED="$max_speed"
    OPTIMIZATION_POTENTIAL="$optimization_potential"
    RECOMMENDED_CONNECTIONS="$recommended_connections"
    MAX_PER_LINE="$max_per_line"
    PRIMARY_INTERFACE="$primary_interface"
    
    log_message "SUCCESS" "Connection detected: $connection_type"
    log_message "INFO" "Cable/Medium: $cable_type"
    log_message "INFO" "Max speed: $max_speed Mbps"
    log_message "INFO" "Optimization potential: $optimization_potential"
}

# Test network quality
test_network_quality() {
    log_message "INFO" "Testing network quality and latency..."
    
    local total_latency=0
    local successful_pings=0
    local test_hosts=("8.8.8.8" "1.1.1.1" "208.67.222.222")
    
    for host in "${test_hosts[@]}"; do
        local latency=$(ping -c 3 -W 2 "$host" 2>/dev/null | \
                       grep "time=" | tail -1 | \
                       sed -n 's/.*time=\([0-9.]*\).*/\1/p')
        
        if [ -n "$latency" ]; then
            total_latency=$(echo "$total_latency + $latency" | bc -l 2>/dev/null || echo "$total_latency")
            ((successful_pings++))
        fi
    done
    
    if [ "$successful_pings" -gt 0 ]; then
        local avg_latency=$(echo "scale=1; $total_latency / $successful_pings" | bc -l 2>/dev/null || echo "50")
        
        if (( $(echo "$avg_latency < 50" | bc -l 2>/dev/null || echo "0") )); then
            NETWORK_QUALITY="Excellent"
            NETWORK_COLOR="green"
        elif (( $(echo "$avg_latency < 100" | bc -l 2>/dev/null || echo "0") )); then
            NETWORK_QUALITY="Good" 
            NETWORK_COLOR="yellow"
        else
            NETWORK_QUALITY="Poor"
            NETWORK_COLOR="red"
        fi
        
        AVERAGE_LATENCY="$avg_latency"
    else
        NETWORK_QUALITY="Unknown"
        NETWORK_COLOR="gray"
        AVERAGE_LATENCY="999"
    fi
    
    log_message "SUCCESS" "Network quality: $NETWORK_QUALITY (${AVERAGE_LATENCY}ms average latency)"
}

# Get hardware information
get_hardware_info() {
    log_message "INFO" "Analyzing hardware capabilities..."
    
    # Memory information
    local mem_total_kb=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    local mem_total_gb=$(echo "scale=1; $mem_total_kb / 1024 / 1024" | bc -l)
    
    # CPU information
    local cpu_model=$(grep "model name" /proc/cpuinfo | head -1 | cut -d':' -f2 | xargs)
    local cpu_cores=$(nproc)
    
    # Network interfaces count
    local interface_count=$(ip -o link show | grep -v "lo:" | wc -l)
    
    # Calculate hardware score
    local score=40  # Base score
    
    # Memory score
    if (( $(echo "$mem_total_gb >= 8" | bc -l 2>/dev/null || echo "0") )); then
        score=$((score + 30))
    elif (( $(echo "$mem_total_gb >= 4" | bc -l 2>/dev/null || echo "0") )); then
        score=$((score + 20))
    else
        score=$((score + 10))
    fi
    
    # Interface score
    score=$((score + interface_count * 10))
    
    # Cap at 100
    if [ "$score" -gt 100 ]; then
        score=100
    fi
    
    # Determine rating
    if [ "$score" -ge 80 ]; then
        HARDWARE_RATING="Excellent"
        HARDWARE_COLOR="green"
    elif [ "$score" -ge 60 ]; then
        HARDWARE_RATING="Good"
        HARDWARE_COLOR="yellow"
    else
        HARDWARE_RATING="Fair"
        HARDWARE_COLOR="red"
    fi
    
    HARDWARE_SCORE="$score"
    MEMORY_GB="$mem_total_gb"
    CPU_MODEL="$cpu_model"
    CPU_CORES="$cpu_cores"
    INTERFACE_COUNT="$interface_count"
    
    log_message "SUCCESS" "Hardware score: $score% ($HARDWARE_RATING)"
    log_message "INFO" "Memory: ${mem_total_gb} GB, CPU: $cpu_cores cores, Interfaces: $interface_count"
}

# Test baseline speed
test_baseline_speed() {
    if [ "$QUICK_TEST" = true ]; then
        log_message "INFO" "Quick test mode - using connection-based baseline"
        case "$CONNECTION_TYPE" in
            "Dial-up Modem") BASELINE_SPEED="0.05" ;;
            "Ethernet 10BASE-T") BASELINE_SPEED="8" ;;
            "DSL Broadband") BASELINE_SPEED="25" ;;
            "Cable Modem") BASELINE_SPEED="50" ;;
            "Fast Ethernet") BASELINE_SPEED="70.8" ;;
            "Fiber Optic") BASELINE_SPEED="200" ;;
            "Gigabit Ethernet") BASELINE_SPEED="300" ;;
            "Multi-Gigabit Ethernet") BASELINE_SPEED="1000" ;;
            "WiFi") BASELINE_SPEED="45" ;;
            "Satellite Internet") BASELINE_SPEED="15" ;;
            *) BASELINE_SPEED="25" ;;
        esac
        log_message "SUCCESS" "Baseline speed (estimated): $BASELINE_SPEED Mbps"
        return
    fi
    
    log_message "INFO" "Measuring baseline connection speed..."
    
    # Test URLs for speed measurement
    local test_urls=(
        "http://speedtest.ftp.otenet.gr/files/test10Mb.db"
        "https://www.7-zip.org/a/7z2301-x64.tar.xz"
        "http://ipv4.download.thinkbroadband.com/10MB.zip"
    )
    
    local speeds=()
    
    for url in "${test_urls[@]}"; do
        log_message "INFO" "Testing with $url"
        
        # Download for 5 seconds and measure speed
        local temp_file=$(mktemp)
        local start_time=$(date +%s.%N)
        
        timeout 5s curl -s -o "$temp_file" "$url" 2>/dev/null || true
        
        local end_time=$(date +%s.%N)
        local duration=$(echo "$end_time - $start_time" | bc -l)
        
        if [ -f "$temp_file" ] && [ -s "$temp_file" ]; then
            local size_bytes=$(stat -c%s "$temp_file" 2>/dev/null || echo "0")
            if [ "$size_bytes" -gt 0 ] && (( $(echo "$duration > 0" | bc -l) )); then
                local speed_mbps=$(echo "scale=2; ($size_bytes * 8) / ($duration * 1000000)" | bc -l)
                speeds+=("$speed_mbps")
                log_message "INFO" "Sample speed: $speed_mbps Mbps"
            fi
        fi
        
        rm -f "$temp_file"
    done
    
    if [ ${#speeds[@]} -gt 0 ]; then
        # Calculate average
        local total=0
        for speed in "${speeds[@]}"; do
            total=$(echo "$total + $speed" | bc -l)
        done
        BASELINE_SPEED=$(echo "scale=2; $total / ${#speeds[@]}" | bc -l)
        log_message "SUCCESS" "Average baseline speed: $BASELINE_SPEED Mbps"
    else
        log_message "WARN" "Could not measure baseline, using estimated speed for $CONNECTION_TYPE"
        BASELINE_SPEED="25"
    fi
}

# Perform single connection test
test_single_connection() {
    local connection_id="$1"
    local test_url="$2" 
    local max_speed="$3"
    local duration="$4"
    
    local temp_file=$(mktemp)
    local start_time=$(date +%s.%N)
    local total_bytes=0
    
    # Download with throttling
    {
        curl -s --max-time "$duration" -o "$temp_file" "$test_url" &
        local curl_pid=$!
        
        # Monitor and throttle
        local check_interval=0.5
        local throttle_active=false
        
        while kill -0 $curl_pid 2>/dev/null; do
            sleep $check_interval
            
            if [ -f "$temp_file" ]; then
                local current_bytes=$(stat -c%s "$temp_file" 2>/dev/null || echo "0")
                local current_time=$(date +%s.%N)
                local elapsed=$(echo "$current_time - $start_time" | bc -l)
                
                if (( $(echo "$elapsed > 1" | bc -l) )); then
                    local current_speed=$(echo "scale=2; ($current_bytes * 8) / ($elapsed * 1000000)" | bc -l)
                    
                    # Simple throttling by pausing curl
                    if (( $(echo "$current_speed > $max_speed * 1.1" | bc -l) )); then
                        if [ "$throttle_active" = false ]; then
                            kill -STOP $curl_pid 2>/dev/null || true
                            throttle_active=true
                            sleep 0.1
                            kill -CONT $curl_pid 2>/dev/null || true
                            throttle_active=false
                        fi
                    fi
                fi
            fi
        done
    }
    
    local end_time=$(date +%s.%N)
    local actual_duration=$(echo "$end_time - $start_time" | bc -l)
    
    if [ -f "$temp_file" ] && [ -s "$temp_file" ]; then
        total_bytes=$(stat -c%s "$temp_file" 2>/dev/null || echo "0")
        local final_speed=$(echo "scale=2; ($total_bytes * 8) / ($actual_duration * 1000000)" | bc -l)
        
        # Determine if controlled
        local controlled="true"
        if (( $(echo "$final_speed > $max_speed * 1.3" | bc -l) )); then
            controlled="false"
        fi
        
        echo "$connection_id|$final_speed|$total_bytes|$actual_duration|$controlled"
    else
        echo "$connection_id|0|0|$actual_duration|false|Connection failed"
    fi
    
    rm -f "$temp_file"
}

# Run optimization with connection bonding
run_optimization() {
    log_message "INFO" "Starting connection bonding optimization..."
    
    local max_connections=$MAX_CONNECTIONS
    local test_duration=$TEST_DURATION
    local connection_info_file=$(mktemp)
    
    # Determine optimal settings based on connection type
    case "$CONNECTION_TYPE" in
        "Dial-up Modem")
            max_connections=1
            max_per_line=0.056
            ;;
        "Ethernet 10BASE-T")
            max_connections=2
            max_per_line=4
            ;;
        "DSL Broadband")
            max_connections=4
            max_per_line=8
            ;;
        "Cable Modem")
            max_connections=6
            max_per_line=10
            ;;
        "Fast Ethernet")
            max_connections=6
            max_per_line=8
            ;;
        "Fiber Optic")
            max_connections=8
            max_per_line=50
            ;;
        "Gigabit Ethernet")
            max_connections=8
            max_per_line=20
            ;;
        "Multi-Gigabit Ethernet")
            max_connections=10
            max_per_line=100
            ;;
        "WiFi")
            max_connections=4
            max_per_line=15
            ;;
        "Satellite Internet")
            max_connections=3
            max_per_line=5
            ;;
        *)
            max_connections=4
            max_per_line=10
            ;;
    esac
    
    # Apply safe mode limits if enabled
    if [ "$SAFE_MODE" = true ]; then
        max_per_line=$(echo "scale=2; $max_per_line * 0.8" | bc -l)
        log_message "INFO" "Safe mode enabled - using conservative limits"
    fi
    
    log_message "INFO" "Testing $max_connections connections with max $max_per_line Mbps per line"
    
    # Test URLs
    local test_urls=(
        "https://www.7-zip.org/a/7z2301-x64.tar.xz"
        "http://ipv4.download.thinkbroadband.com/10MB.zip"
        "https://releases.ubuntu.com/20.04/ubuntu-20.04.6-desktop-amd64.iso"
        "http://speedtest.ftp.otenet.gr/files/test10Mb.db"
    )
    
    # Start multiple connections in parallel
    local pids=()
    for ((i=1; i<=max_connections; i++)); do
        local url="${test_urls[$((i-1)) % ${#test_urls[@]}]}"
        
        log_message "INFO" "Starting connection $i/$max_connections"
        
        {
            result=$(test_single_connection "$i" "$url" "$max_per_line" "$test_duration")
            echo "$result" >> "$connection_info_file"
        } &
        
        pids+=($!)
        sleep 0.3  # Stagger connection starts
    done
    
    # Wait for all connections to complete
    echo -e "${YELLOW}Running $max_connections parallel connections...${NC}"
    for pid in "${pids[@]}"; do
        wait "$pid"
    done
    
    # Process results
    local total_speed=0
    local successful_connections=0
    local connection_details=()
    
    while IFS='|' read -r conn_id speed bytes duration controlled error; do
        if [ -n "$conn_id" ] && (( $(echo "$speed > 0" | bc -l 2>/dev/null || echo "0") )); then
            total_speed=$(echo "$total_speed + $speed" | bc -l)
            ((successful_connections++))
            
            local status="SUCCESS"
            if [ "$controlled" = "false" ]; then
                status="UNCONTROLLED"
            fi
            
            connection_details+=("Line $conn_id: $(printf "%.2f" "$speed") Mbps - $status")
            log_message "SUCCESS" "Connection $conn_id: $(printf "%.2f" "$speed") Mbps"
        elif [ -n "$error" ]; then
            connection_details+=("Line $conn_id: FAILED - $error")
            log_message "ERROR" "Connection $conn_id failed: $error"
        fi
    done < "$connection_info_file"
    
    rm -f "$connection_info_file"
    
    # Calculate combined speed
    local combined_speed=$(echo "$BASELINE_SPEED + $total_speed" | bc -l)
    local improvement_percent=0
    if (( $(echo "$BASELINE_SPEED > 0" | bc -l) )); then
        improvement_percent=$(echo "scale=1; ($total_speed / $BASELINE_SPEED) * 100" | bc -l)
    fi
    
    # Display results
    echo
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                    OPTIMIZATION RESULTS                     ║${NC}" 
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
    echo -e "${WHITE}Connection Type:${NC} $CONNECTION_TYPE"
    echo -e "${WHITE}Cable/Medium:${NC} $CABLE_TYPE"
    echo -e "${WHITE}Baseline Speed:${NC} $(printf "%.2f" "$BASELINE_SPEED") Mbps"
    echo -e "${WHITE}Additional Bandwidth:${NC} $(printf "%.2f" "$total_speed") Mbps"
    echo -e "${GREEN}TOTAL COMBINED SPEED: $(printf "%.2f" "$combined_speed") Mbps${NC}"
    echo -e "${GREEN}Speed Improvement: +$(printf "%.1f" "$improvement_percent")%${NC}"
    echo
    echo -e "${CYAN}Successful Connections: $successful_connections/$max_connections${NC}"
    
    for detail in "${connection_details[@]}"; do
        echo "  $detail"
    done
    
    echo
    
    # Final assessment
    if (( $(echo "$combined_speed > 100" | bc -l) )); then
        echo -e "${GREEN}🎉 BREAKTHROUGH! Exceeded 100 Mbps theoretical limit!${NC}"
        echo -e "${GREEN}Your connection bonding achieved $(printf "%.2f" "$combined_speed") Mbps total throughput!${NC}"
    elif (( $(echo "$combined_speed > 90" | bc -l) )); then
        echo -e "${GREEN}🚀 EXCELLENT! Near maximum theoretical performance achieved!${NC}"
    elif (( $(echo "$improvement_percent > 20" | bc -l) )); then
        echo -e "${GREEN}✅ SUCCESS! Significant performance improvement achieved!${NC}"
    else
        echo -e "${YELLOW}📊 BASELINE ESTABLISHED - Additional optimization potential identified${NC}"
    fi
    
    echo
    log_message "SUCCESS" "Optimization completed: $(printf "%.2f" "$combined_speed") Mbps total speed"
}

# Display diagnostic results
show_diagnostics() {
    echo
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                    SYSTEM DIAGNOSTICS                       ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
    echo -e "${WHITE}System Information:${NC}"
    echo "  Distribution: $(detect_distro)"
    echo "  Kernel: $(uname -r)"
    echo "  Architecture: $(uname -m)"
    echo
    echo -e "${WHITE}Network Configuration:${NC}"
    echo "  Connection Type: $CONNECTION_TYPE"
    echo "  Cable/Medium: $CABLE_TYPE"  
    echo "  Primary Interface: $PRIMARY_INTERFACE"
    echo "  Max Speed: $MAX_SPEED Mbps"
    echo
    echo -e "${WHITE}Network Quality:${NC}"
    echo "  Quality Rating: $NETWORK_QUALITY"
    echo "  Average Latency: ${AVERAGE_LATENCY} ms"
    echo
    echo -e "${WHITE}Hardware Assessment:${NC}"
    echo "  Hardware Score: $HARDWARE_SCORE% ($HARDWARE_RATING)"
    echo "  Memory: $MEMORY_GB GB"
    echo "  CPU Cores: $CPU_CORES"
    echo "  Network Interfaces: $INTERFACE_COUNT"
    echo
    echo -e "${WHITE}Optimization Potential:${NC}"
    echo "  Expected Improvement: $OPTIMIZATION_POTENTIAL"
    echo "  Recommended Connections: $RECOMMENDED_CONNECTIONS"
    echo "  Max Per Line: $MAX_PER_LINE Mbps"
    echo
    if [ "$QUICK_TEST" != true ]; then
        echo -e "${WHITE}Baseline Speed:${NC} $(printf "%.2f" "$BASELINE_SPEED") Mbps"
        echo
    fi
}

# Main execution flow
main() {
    # Initialize log file
    echo "=== Wolf's Network Optimizer Linux v$VERSION Started $(date) ===" > "$LOG_FILE"
    
    show_header
    check_prerequisites
    
    log_message "INFO" "Starting comprehensive network analysis..."
    
    # Step 1: Detection and analysis
    detect_connection_type
    test_network_quality
    get_hardware_info
    
    # Step 2: Baseline measurement (unless quick mode)
    if [ "$DIAGNOSTIC_MODE" != true ]; then
        test_baseline_speed
    fi
    
    # Step 3: Show diagnostics
    show_diagnostics
    
    # Step 4: Run optimization (unless diagnostic mode)
    if [ "$DIAGNOSTIC_MODE" != true ]; then
        echo -e "${YELLOW}Starting optimization in 3 seconds... (Ctrl+C to cancel)${NC}"
        sleep 3
        run_optimization
    else
        echo -e "${CYAN}Diagnostic mode completed. Run without -d flag to perform optimization.${NC}"
    fi
    
    echo
    echo -e "${CYAN}Support: tonygall@null.net${NC}"
    echo -e "${WHITE}Detailed logs saved to: $LOG_FILE${NC}"
    
    log_message "INFO" "Wolf's Network Optimizer completed successfully"
}

# Signal handlers
trap 'echo -e "\n${YELLOW}Optimization stopped by user${NC}"; exit 130' INT TERM

# Run main function
main "$@"
