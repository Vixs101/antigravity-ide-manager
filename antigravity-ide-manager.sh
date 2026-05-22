#!/usr/bin/env bash
# Antigravity IDE Standalone Manager
set -euo pipefail

# ANSI color codes
COLOR_INFO="\033[38;5;39m"
COLOR_SUCCESS="\033[38;5;76m"
COLOR_WARNING="\033[38;5;214m"
COLOR_ERROR="\033[38;5;196m"
COLOR_RESET="\033[0m"

log_info() {
    echo -e "${COLOR_INFO}[INFO]${COLOR_RESET} $*"
}

log_success() {
    echo -e "${COLOR_SUCCESS}[SUCCESS]${COLOR_RESET} $*"
}

log_warning() {
    echo -e "${COLOR_WARNING}[WARNING]${COLOR_RESET} $*"
}

log_error() {
    echo -e "${COLOR_ERROR}[ERROR]${COLOR_RESET} $*"
}

# Directories and files
LOCAL_IDE_DIR="$HOME/.local/share/antigravity-ide"
LOCAL_BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/.local/share/applications"
OLD_EXT_DIR="$HOME/.antigravity/extensions"
NEW_EXT_DIR="$HOME/.antigravity-ide/extensions"
OLD_CONFIG_DIR="$HOME/.config/Antigravity"
NEW_CONFIG_DIR="$HOME/.config/antigravity-ide"

show_help() {
    echo "Antigravity IDE Standalone Manager Utility"
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  status       Check the status of Antigravity IDE installations, symlinks, desktop entries, and configurations."
    echo "  install      Set up the standalone Antigravity IDE integrations (desktop entries, terminal wrapper, URL schemes, and migrations)."
    echo "  uninstall    Remove the local Antigravity IDE integrations and configurations."
    echo "  migrate      Copy extensions and User preferences/settings from Antigravity 1.x to 2.x directories."
    echo "  help         Show this help menu."
}

cmd_status() {
    log_info "Checking Antigravity IDE installation status..."
    echo "--------------------------------------------------------"
    
    # 1. Check system package
    if rpm -q antigravity &>/dev/null; then
        local sys_ver
        sys_ver=$(rpm -q --qf "%{VERSION}" antigravity)
        log_warning "System-wide RPM package 'antigravity' (v${sys_ver}) is installed."
        log_warning "  - Executable: /usr/bin/antigravity -> $(readlink -f /usr/bin/antigravity)"
        log_warning "  - Recommendation: Uninstall it using 'sudo dnf remove antigravity' to avoid conflicts with version 2.x."
    else
        log_success "System-wide RPM package 'antigravity' is not installed."
    fi

    # 2. Check local IDE binary
    if [ -f "$LOCAL_IDE_DIR/antigravity-ide" ]; then
        local local_ver="Unknown"
        if [ -f "$LOCAL_IDE_DIR/resources/app/product.json" ]; then
            local_ver=$(grep -oP '"ideVersion":\s*"\K[^"]+' "$LOCAL_IDE_DIR/resources/app/product.json" || echo "Unknown")
        fi
        log_success "Local IDE (v${local_ver}) is present in: $LOCAL_IDE_DIR"
    else
        log_error "Local IDE binary not found at $LOCAL_IDE_DIR/antigravity-ide."
        log_info "  - Ensure that the standalone IDE is extracted in $LOCAL_IDE_DIR"
    fi

    # 3. Check shell wrapper symlink
    if [ -L "$LOCAL_BIN_DIR/antigravity-ide" ]; then
        local target
        target=$(readlink -f "$LOCAL_BIN_DIR/antigravity-ide")
        if [ "$target" = "$LOCAL_IDE_DIR/antigravity-ide" ]; then
            log_success "Shell symlink is correctly configured: $LOCAL_BIN_DIR/antigravity-ide -> $target"
        else
            log_warning "Shell symlink $LOCAL_BIN_DIR/antigravity-ide exists but points to $target (expected $LOCAL_IDE_DIR/antigravity-ide)"
        fi
    else
        log_warning "Shell symlink $LOCAL_BIN_DIR/antigravity-ide is missing."
    fi

    # 4. Check desktop integration
    if [ -f "$DESKTOP_DIR/antigravity-ide.desktop" ]; then
        log_success "Desktop entry registered: $DESKTOP_DIR/antigravity-ide.desktop"
    else
        log_warning "Desktop entry $DESKTOP_DIR/antigravity-ide.desktop is missing."
    fi
    if [ -f "$DESKTOP_DIR/antigravity-ide-url-handler.desktop" ]; then
        log_success "URL Handler desktop entry registered: $DESKTOP_DIR/antigravity-ide-url-handler.desktop"
    else
        log_warning "URL Handler desktop entry $DESKTOP_DIR/antigravity-ide-url-handler.desktop is missing."
    fi

    # 5. Check configuration and extensions
    if [ -d "$OLD_EXT_DIR" ]; then
        local old_count
        old_count=$(find "$OLD_EXT_DIR" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l || echo "0")
        log_info "Old IDE extensions folder: $OLD_EXT_DIR ($old_count extensions)"
    fi
    if [ -d "$NEW_EXT_DIR" ]; then
        local new_count
        new_count=$(find "$NEW_EXT_DIR" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l || echo "0")
        log_info "New IDE extensions folder: $NEW_EXT_DIR ($new_count extensions)"
    fi
    if [ -f "$OLD_CONFIG_DIR/User/settings.json" ]; then
        log_info "Old IDE settings found: $OLD_CONFIG_DIR/User/settings.json"
    fi
    if [ -f "$NEW_CONFIG_DIR/User/settings.json" ]; then
        log_info "New IDE settings found: $NEW_CONFIG_DIR/User/settings.json"
    fi
    echo "--------------------------------------------------------"
}

cmd_migrate() {
    log_info "Starting configuration and extension migration..."

    # Migrate Extensions
    if [ -d "$OLD_EXT_DIR" ]; then
        local old_count
        old_count=$(find "$OLD_EXT_DIR" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l || echo "0")
        if [ "$old_count" -gt 0 ]; then
            log_info "Found $old_count extensions in $OLD_EXT_DIR."
            mkdir -p "$NEW_EXT_DIR"
            log_info "Copying extensions to $NEW_EXT_DIR..."
            cp -rn "$OLD_EXT_DIR"/* "$NEW_EXT_DIR"/ || true
            log_success "Extensions copied successfully."
        else
            log_info "No user extensions found in $OLD_EXT_DIR."
        fi
    else
        log_warning "Old extensions directory $OLD_EXT_DIR does not exist. Skipping extensions migration."
    fi

    # Migrate User Settings
    if [ -d "$OLD_CONFIG_DIR/User" ]; then
        log_info "Found user configurations in $OLD_CONFIG_DIR/User."
        mkdir -p "$NEW_CONFIG_DIR/User"
        log_info "Copying settings.json, keybindings.json, and snippets..."
        if [ -f "$OLD_CONFIG_DIR/User/settings.json" ]; then
            cp -n "$OLD_CONFIG_DIR/User/settings.json" "$NEW_CONFIG_DIR/User/settings.json" || true
        fi
        if [ -f "$OLD_CONFIG_DIR/User/keybindings.json" ]; then
            cp -n "$OLD_CONFIG_DIR/User/keybindings.json" "$NEW_CONFIG_DIR/User/keybindings.json" || true
        fi
        if [ -d "$OLD_CONFIG_DIR/User/snippets" ]; then
            cp -rn "$OLD_CONFIG_DIR/User/snippets" "$NEW_CONFIG_DIR/User/" || true
        fi
        log_success "Configuration settings copied successfully."
    else
        log_warning "Old configuration directory $OLD_CONFIG_DIR/User does not exist. Skipping settings migration."
    fi
}

cmd_install() {
    log_info "Installing Standalone Antigravity IDE integrations..."

    # Check if binary is present
    if [ ! -f "$LOCAL_IDE_DIR/antigravity-ide" ]; then
        log_error "Executable $LOCAL_IDE_DIR/antigravity-ide not found!"
        log_info "Please ensure the standalone Antigravity IDE (VS Code fork) is extracted to $LOCAL_IDE_DIR."
        log_info "You can download it from: https://antigravity.google/download"
        exit 1
    fi

    # Create local bin path
    mkdir -p "$LOCAL_BIN_DIR"
    
    # Create symlink for terminal command
    if [ -L "$LOCAL_BIN_DIR/antigravity-ide" ] || [ -f "$LOCAL_BIN_DIR/antigravity-ide" ]; then
        rm -f "$LOCAL_BIN_DIR/antigravity-ide"
    fi
    ln -s "$LOCAL_IDE_DIR/antigravity-ide" "$LOCAL_BIN_DIR/antigravity-ide"
    log_success "Created wrapper symlink at $LOCAL_BIN_DIR/antigravity-ide"

    # Create desktop files directory if needed
    mkdir -p "$DESKTOP_DIR"

    # Icon path
    local icon_path="$LOCAL_IDE_DIR/resources/app/resources/linux/code.png"
    if [ ! -f "$icon_path" ]; then
        icon_path="antigravity-ide" # Fallback to standard theme icon name
    fi

    log_info "Generating desktop entry: $DESKTOP_DIR/antigravity-ide.desktop"
    cat <<EOF > "$DESKTOP_DIR/antigravity-ide.desktop"
[Desktop Entry]
Name=Antigravity IDE
Comment=Experience liftoff (IDE)
GenericName=Text Editor
Exec=$LOCAL_IDE_DIR/antigravity-ide %F
Icon=$icon_path
Type=Application
StartupNotify=false
StartupWMClass=antigravity-ide
Categories=TextEditor;Development;IDE;
MimeType=application/x-antigravity-workspace;
Actions=new-empty-window;
Keywords=vscode;

[Desktop Action new-empty-window]
Name=New Empty Window
Exec=$LOCAL_IDE_DIR/antigravity-ide --new-window %F
Icon=$icon_path
EOF
    chmod +x "$DESKTOP_DIR/antigravity-ide.desktop"

    log_info "Generating URL handler entry: $DESKTOP_DIR/antigravity-ide-url-handler.desktop"
    cat <<EOF > "$DESKTOP_DIR/antigravity-ide-url-handler.desktop"
[Desktop Entry]
Name=Antigravity IDE - URL Handler
Comment=Experience liftoff (IDE)
GenericName=Text Editor
Exec=$LOCAL_IDE_DIR/antigravity-ide --open-url %U
Icon=$icon_path
Type=Application
NoDisplay=true
StartupNotify=true
Categories=Utility;TextEditor;Development;IDE;
MimeType=x-scheme-handler/antigravity-ide;
Keywords=vscode;
EOF
    chmod +x "$DESKTOP_DIR/antigravity-ide-url-handler.desktop"

    # Register mime type
    log_info "Registering x-scheme-handler/antigravity-ide..."
    xdg-mime default antigravity-ide-url-handler.desktop x-scheme-handler/antigravity-ide || true
    
    # Update desktop database
    log_info "Updating desktop database..."
    update-desktop-database "$DESKTOP_DIR" || true

    # Offer migration
    echo ""
    read -p "Would you like to migrate extensions and settings from your 1.x installation? [Y/n] " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ || -z $REPLY ]]; then
        cmd_migrate
    fi

    # Advise about old package
    if rpm -q antigravity &>/dev/null; then
        echo ""
        log_warning "System-wide RPM package 'antigravity' is currently installed."
        log_warning "To avoid executable path conflicts, please remove it by running:"
        log_warning "  sudo dnf remove antigravity"
    fi

    log_success "Installation and desktop integration completed!"
}

cmd_uninstall() {
    log_info "Uninstalling Standalone Antigravity IDE integrations..."

    # Remove desktop configurations
    if [ -f "$DESKTOP_DIR/antigravity-ide.desktop" ]; then
        rm "$DESKTOP_DIR/antigravity-ide.desktop"
        log_success "Removed $DESKTOP_DIR/antigravity-ide.desktop"
    fi
    if [ -f "$DESKTOP_DIR/antigravity-ide-url-handler.desktop" ]; then
        rm "$DESKTOP_DIR/antigravity-ide-url-handler.desktop"
        log_success "Removed $DESKTOP_DIR/antigravity-ide-url-handler.desktop"
    fi
    
    # Remove terminal wrappers
    if [ -L "$LOCAL_BIN_DIR/antigravity-ide" ] || [ -f "$LOCAL_BIN_DIR/antigravity-ide" ]; then
        rm -f "$LOCAL_BIN_DIR/antigravity-ide"
        log_success "Removed symlink $LOCAL_BIN_DIR/antigravity-ide"
    fi

    # Update desktop database
    update-desktop-database "$DESKTOP_DIR" || true

    # Ask to remove settings/extensions
    if [ -d "$NEW_CONFIG_DIR" ] || [ -d "$NEW_EXT_DIR" ] || [ -d "$HOME/.antigravity-ide" ]; then
        read -p "Would you like to delete your local configurations and extensions (~/.antigravity-ide & ~/.config/antigravity-ide)? [y/N] " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf "$NEW_CONFIG_DIR" "$HOME/.antigravity-ide"
            log_success "Purged configurations and extensions."
        fi
    fi

    # Ask to remove application folder
    if [ -d "$LOCAL_IDE_DIR" ]; then
        read -p "Would you like to delete the application binary directory $LOCAL_IDE_DIR? [y/N] " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf "$LOCAL_IDE_DIR"
            log_success "Deleted $LOCAL_IDE_DIR"
        fi
    fi

    log_success "Standalone IDE integrations uninstalled successfully."
}

# Main command dispatcher
if [ $# -lt 1 ]; then
    show_help
    exit 0
fi

case "$1" in
    status)
        cmd_status
        ;;
    install)
        cmd_install
        ;;
    uninstall)
        cmd_uninstall
        ;;
    migrate)
        cmd_migrate
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        log_error "Unknown command: $1"
        show_help
        exit 1
        ;;
esac
