#!/bin/bash

# Wolf's Network Optimizer - Linux Universal Installer
# Automatically installs dependencies and sets up the optimizer
# Copyright © 2025 Wolf's Engineering Solutions

# Support Contact: tonygall@null.net

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_NAME="wolf_network_optimizer_linux.sh"
INSTALL_DIR="$HOME/wolf-optimizer"
DESKTOP_FILE="$HOME/.local/share/applications/wolf-optimizer.desktop"

# Show header
show_header() {
    echo -e "${GREEN}"
    cat << "EOF"
    ╔══════════════════════════════════════════════════════════════╗
    ║           Wolf's Network Optimizer - Linux Installer        ║
    ║                                                              ║
    ║  🐧 Universal Linux installation with dependency management  ║
    ╚══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo -e "${CYAN}Support & Feedback: tonygall@null.net${NC}"
    echo
}

# Detect Linux distribution
detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        DISTRO="$ID"
        DISTRO_NAME="$NAME"
        DISTRO_VERSION="$VERSION"
    elif [ -f /etc/redhat-release ]; then
        DISTRO="rhel"
        DISTRO_NAME="Red Hat Enterprise Linux"
    elif [ -f /etc/debian_version ]; then
        DISTRO="debian" 
        DISTRO_NAME="Debian"
    else
        DISTRO="unknown"
        DISTRO_NAME="Unknown Linux Distribution"
    fi
    
    echo -e "${GREEN}Detected distribution: $DISTRO_NAME${NC}"
}

# Check if running as root
check_root() {
    if [ "$EUID" -eq 0 ]; then
        echo -e "${YELLOW}Warning: Running as root. For security, consider running as a regular user.${NC}"
        echo -e "${YELLOW}Installation will continue, but the optimizer itself doesn't need root privileges.${NC}"
        echo
    fi
}

# Install dependencies based on distribution
install_dependencies() {
    echo -e "${CYAN}Installing required dependencies...${NC}"
    
    case "$DISTRO" in
        "ubuntu"|"debian"|"linuxmint"|"pop")
            echo "Using apt package manager..."
            if command -v apt-get >/dev/null 2>&1; then
                sudo apt-get update
                sudo apt-get install -y curl wget iputils-ping iproute2 net-tools bc
                
                # Optional packages
                echo -e "${YELLOW}Installing optional packages for enhanced functionality...${NC}"
                sudo apt-get install -y speedtest-cli lsb-release || true
            else
                echo -e "${RED}Error: apt-get not found${NC}"
                exit 1
            fi
            ;;
            
        "fedora"|"centos"|"rhel"|"rocky"|"almalinux")
            echo "Using dnf/yum package manager..."
            if command -v dnf >/dev/null 2>&1; then
                sudo dnf install -y curl wget iputils iproute net-tools bc
                sudo dnf install -y speedtest-cli redhat-lsb-core || true
            elif command -v yum >/dev/null 2>&1; then
                sudo yum install -y curl wget iputils iproute net-tools bc
                sudo yum install -y speedtest-cli redhat-lsb-core || true
            else
                echo -e "${RED}Error: Neither dnf nor yum found${NC}"
                exit 1
            fi
            ;;
            
        "arch"|"manjaro"|"endeavouros")
            echo "Using pacman package manager..."
            if command -v pacman >/dev/null 2>&1; then
                sudo pacman -Sy --noconfirm curl wget iputils iproute2 net-tools bc
                
                # Try to install AUR packages if yay is available
                if command -v yay >/dev/null 2>&1; then
                    yay -S --noconfirm speedtest-cli || true
                fi
            else
                echo -e "${RED}Error: pacman not found${NC}"
                exit 1
            fi
            ;;
            
        "opensuse"|"opensuse-leap"|"opensuse-tumbleweed"|"sles")
            echo "Using zypper package manager..."
            if command -v zypper >/dev/null 2>&1; then
                sudo zypper refresh
                sudo zypper install -y curl wget iputils net-tools bc
                sudo zypper install -y python3-speedtest-cli || true
            else
                echo -e "${RED}Error: zypper not found${NC}"
                exit 1
            fi
            ;;
            
        "alpine")
            echo "Using apk package manager..."
            if command -v apk >/dev/null 2>&1; then
                sudo apk update
                sudo apk add curl wget iputils iproute2 net-tools bc bash
                sudo apk add speedtest-cli || true
            else
                echo -e "${RED}Error: apk not found${NC}"
                exit 1
            fi
            ;;
            
        *)
            echo -e "${YELLOW}Unknown distribution. Attempting generic installation...${NC}"
            echo "Please manually install the following packages:"
            echo "  - curl"
            echo "  - wget" 
            echo "  - ping (iputils)"
            echo "  - ip (iproute2)"
            echo "  - netstat (net-tools)"
            echo "  - bc"
            echo
            read -p "Press Enter after installing the required packages, or Ctrl+C to exit..."
            ;;
    esac
    
    echo -e "${GREEN}Dependencies installed successfully!${NC}"
}

# Verify dependencies
verify_dependencies() {
    echo -e "${CYAN}Verifying required dependencies...${NC}"
    
    local missing_deps=()
    local required_commands=("curl" "wget" "ping" "ip" "netstat" "bc")
    
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing_deps+=("$cmd")
        fi
    done
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo -e "${RED}Error: Missing required dependencies: ${missing_deps[*]}${NC}"
        echo "Please install them manually and run this installer again."
        exit 1
    fi
    
    echo -e "${GREEN}All required dependencies are available!${NC}"
    
    # Check optional dependencies
    local optional_commands=("speedtest-cli")
    for cmd in "${optional_commands[@]}"; do
        if command -v "$cmd" >/dev/null 2>&1; then
            echo -e "${GREEN}Optional dependency found: $cmd${NC}"
        else
            echo -e "${YELLOW}Optional dependency missing: $cmd (can be installed later)${NC}"
        fi
    done
}

# Create installation directory
setup_installation() {
    echo -e "${CYAN}Setting up installation directory...${NC}"
    
    # Create installation directory
    mkdir -p "$INSTALL_DIR"
    
    # Check if script file exists in current directory
    if [ -f "./$SCRIPT_NAME" ]; then
        echo "Copying optimizer script..."
        cp "./$SCRIPT_NAME" "$INSTALL_DIR/"
        chmod +x "$INSTALL_DIR/$SCRIPT_NAME"
    else
        echo -e "${YELLOW}Optimizer script not found in current directory.${NC}"
        echo "Please download $SCRIPT_NAME and place it in the installation directory:"
        echo "$INSTALL_DIR"
        echo
        echo "You can download it with:"
        echo "wget -O $INSTALL_DIR/$SCRIPT_NAME https://example.com/wolf_network_optimizer_linux.sh"
        echo "chmod +x $INSTALL_DIR/$SCRIPT_NAME"
    fi
    
    # Copy documentation if available
    for doc in "README_LINUX.md" "USER_GUIDE_LINUX.md" "TECHNICAL_GUIDE_LINUX.md"; do
        if [ -f "./$doc" ]; then
            cp "./$doc" "$INSTALL_DIR/"
            echo "Copied documentation: $doc"
        fi
    done
    
    echo -e "${GREEN}Installation directory created: $INSTALL_DIR${NC}"
}

# Create desktop entry
create_desktop_entry() {
    echo -e "${CYAN}Creating desktop entry...${NC}"
    
    # Create .local/share/applications directory if it doesn't exist
    mkdir -p "$(dirname "$DESKTOP_FILE")"
    
    cat > "$DESKTOP_FILE" << EOF
[Desktop Entry]
Name=Wolf's Network Optimizer
Comment=Intelligent Connection Bonding & Speed Optimization
Exec=x-terminal-emulator -e '$INSTALL_DIR/$SCRIPT_NAME'
Icon=network-wired
Terminal=true
Type=Application
Categories=Network;System;
Keywords=network;speed;optimization;internet;bandwidth;
StartupNotify=true
EOF
    
    chmod +x "$DESKTOP_FILE"
    echo -e "${GREEN}Desktop entry created: $DESKTOP_FILE${NC}"
}

# Create command line alias
create_alias() {
    echo -e "${CYAN}Setting up command line alias...${NC}"
    
    local shell_rc=""
    
    # Determine shell configuration file
    if [ -n "$BASH_VERSION" ]; then
        if [ -f "$HOME/.bashrc" ]; then
            shell_rc="$HOME/.bashrc"
        elif [ -f "$HOME/.bash_profile" ]; then
            shell_rc="$HOME/.bash_profile"
        fi
    elif [ -n "$ZSH_VERSION" ]; then
        shell_rc="$HOME/.zshrc"
    fi
    
    if [ -n "$shell_rc" ]; then
        # Add alias if it doesn't already exist
        if ! grep -q "alias wolf-optimizer" "$shell_rc" 2>/dev/null; then
            echo "" >> "$shell_rc"
            echo "# Wolf's Network Optimizer" >> "$shell_rc"
            echo "alias wolf-optimizer='$INSTALL_DIR/$SCRIPT_NAME'" >> "$shell_rc"
            echo "alias wolf-opt='$INSTALL_DIR/$SCRIPT_NAME -d'" >> "$shell_rc"
            
            echo -e "${GREEN}Added command line aliases to $shell_rc${NC}"
            echo "  wolf-optimizer  - Run full optimization"
            echo "  wolf-opt        - Run diagnostics only"
            echo
            echo -e "${YELLOW}Restart your terminal or run 'source $shell_rc' to use the aliases${NC}"
        else
            echo -e "${YELLOW}Aliases already exist in $shell_rc${NC}"
        fi
    else
        echo -e "${YELLOW}Could not determine shell configuration file${NC}"
        echo "You can manually add this alias to your shell configuration:"
        echo "alias wolf-optimizer='$INSTALL_DIR/$SCRIPT_NAME'"
    fi
}

# Create uninstaller
create_uninstaller() {
    echo -e "${CYAN}Creating uninstaller script...${NC}"
    
    cat > "$INSTALL_DIR/uninstall.sh" << 'EOF'
#!/bin/bash

# Wolf's Network Optimizer Uninstaller
echo "Uninstalling Wolf's Network Optimizer..."

# Remove installation directory
INSTALL_DIR="$HOME/wolf-optimizer"
if [ -d "$INSTALL_DIR" ]; then
    rm -rf "$INSTALL_DIR"
    echo "Removed installation directory: $INSTALL_DIR"
fi

# Remove desktop entry
DESKTOP_FILE="$HOME/.local/share/applications/wolf-optimizer.desktop"
if [ -f "$DESKTOP_FILE" ]; then
    rm -f "$DESKTOP_FILE"
    echo "Removed desktop entry: $DESKTOP_FILE"
fi

# Remove aliases from shell configuration
for shell_rc in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.zshrc"; do
    if [ -f "$shell_rc" ]; then
        if grep -q "# Wolf's Network Optimizer" "$shell_rc"; then
            # Remove the comment line and the two alias lines
            sed -i '/# Wolf'\''s Network Optimizer/,+2d' "$shell_rc"
            echo "Removed aliases from $shell_rc"
        fi
    fi
done

echo "Wolf's Network Optimizer has been uninstalled."
echo "You may need to restart your terminal for alias changes to take effect."
EOF
    
    chmod +x "$INSTALL_DIR/uninstall.sh"
    echo -e "${GREEN}Uninstaller created: $INSTALL_DIR/uninstall.sh${NC}"
}

# Run quick test
run_quick_test() {
    echo -e "${CYAN}Running quick diagnostic test...${NC}"
    
    if [ -f "$INSTALL_DIR/$SCRIPT_NAME" ]; then
        echo "Testing the installation..."
        "$INSTALL_DIR/$SCRIPT_NAME" --quick --diagnostic
        echo
        echo -e "${GREEN}Installation test completed!${NC}"
    else
        echo -e "${YELLOW}Optimizer script not found. Please download it manually.${NC}"
    fi
}

# Show installation summary
show_summary() {
    echo -e "${GREEN}"
    cat << "EOF"
    ╔══════════════════════════════════════════════════════════════╗
    ║                   INSTALLATION COMPLETE                     ║
    ╚══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    
    echo -e "${WHITE}Installation Summary:${NC}"
    echo "  Installation Directory: $INSTALL_DIR"
    echo "  Main Script: $INSTALL_DIR/$SCRIPT_NAME"
    echo "  Desktop Entry: $DESKTOP_FILE"
    echo "  Uninstaller: $INSTALL_DIR/uninstall.sh"
    echo
    
    echo -e "${CYAN}How to use:${NC}"
    echo "  1. Command line: $INSTALL_DIR/$SCRIPT_NAME"
    echo "  2. Desktop: Look for 'Wolf's Network Optimizer' in applications"
    echo "  3. Alias: wolf-optimizer (after restarting terminal)"
    echo
    
    echo -e "${CYAN}Common commands:${NC}"
    echo "  $INSTALL_DIR/$SCRIPT_NAME                    # Full optimization"
    echo "  $INSTALL_DIR/$SCRIPT_NAME -d                # Diagnostics only" 
    echo "  $INSTALL_DIR/$SCRIPT_NAME --help            # Show help"
    echo "  $INSTALL_DIR/uninstall.sh                   # Uninstall"
    echo
    
    echo -e "${GREEN}Support: tonygall@null.net${NC}"
    echo -e "${WHITE}Documentation: $INSTALL_DIR/README_LINUX.md${NC}"
    echo
    
    echo -e "${YELLOW}Next steps:${NC}"
    echo "1. Restart your terminal to use command aliases"
    echo "2. Run 'wolf-optimizer -d' to test your setup"
    echo "3. Run 'wolf-optimizer' to optimize your internet speed"
    echo
}

# Main installation function
main() {
    show_header
    
    echo -e "${CYAN}Starting Wolf's Network Optimizer installation...${NC}"
    echo
    
    detect_distro
    check_root
    
    echo -e "${YELLOW}This installer will:${NC}"
    echo "1. Install required system dependencies"
    echo "2. Set up the optimizer in $INSTALL_DIR"
    echo "3. Create desktop entry and command aliases"
    echo "4. Run a quick test to verify installation"
    echo
    
    read -p "Continue with installation? (y/N): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Installation cancelled."
        exit 0
    fi
    
    echo
    install_dependencies
    verify_dependencies
    setup_installation
    create_desktop_entry
    create_alias
    create_uninstaller
    
    echo
    run_quick_test
    
    echo
    show_summary
}

# Run main function
main "$@"
