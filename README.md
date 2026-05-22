# Antigravity IDE Standalone Manager

A comprehensive shell-based utility designed to manage the installation, desktop integration, and preference/extension migration of the standalone **Antigravity IDE 2.x** (specifically for Fedora 44 and similar RPM-based Linux systems).

---

## The Problem & Solution

### The Problem
When Antigravity IDE 2.x was released, the editor was separated from the core orchestrator package and distributed as a standalone local directory. Consequently:
1. Running the new IDE standalone prevents it from detecting your previously installed extensions and keybindings because the search path changed.
2. The standalone binary is not automatically integrated into the system desktop environment (e.g., Application Launcher menus, terminal commands, or custom URL protocols).
3. The legacy system-wide `antigravity` RPM package conflicts with the terminal command execution of the new standalone local package.

### The Solution
This manager utility automates:
- **System Integration**: Generates desktop entries, links terminal commands, and registers custom URL schemes (`antigravity-ide://`).
- **Seamless Migration**: Detects and copies settings (`settings.json`, keybindings, snippets) and extensions safely from version 1.x to 2.x paths.
- **Conflict Detection**: Audits your system to warn you of legacy RPM package conflicts.

---

## Directory Reference Table

Understanding the path layouts for the editor data, configurations, and the backend agent systems:

| Path | Type | Description |
| :--- | :--- | :--- |
| **`~/.antigravity/`** | Editor Data (1.x) | Storage location of user extensions for the legacy Antigravity 1.x IDE. |
| **`~/.config/Antigravity/`** | Editor Config (1.x) | Storage location of settings, keybindings, and snippets for the legacy 1.x IDE. |
| **`~/.antigravity-ide/`** | Editor Data (2.x) | Storage location of user extensions for the new standalone Antigravity IDE 2.x. |
| **`~/.config/antigravity-ide/`** | Editor Config (2.x) | Storage location of configurations (`settings.json`, keybindings, snippets) for the new 2.x IDE. |
| **`~/.gemini/antigravity/`** | Agent System (Core) | Internal runtime data, logs, and brain/state files for the **Antigravity AI Agent** system (the AI assistant itself). |
| **`~/.gemini/antigravity-ide/`** | Agent System (IDE Plugin) | Configuration specifically enabling the IDE-to-agent communication backend. |

---

## How to Run

### Prerequisites
- Fedora 44 (or compatible Linux distribution)
- Standalone Antigravity IDE extracted to `~/.local/share/antigravity-ide`

### Setup Steps
1. Clone this repository or copy the manager script to your directory:
   ```bash
   git clone https://github.com/Vixs101/antigravity-ide-manager ~/Documents/antigravity-ide-manager
   cd ~/Documents/antigravity-ide-manager
   ```
2. Make the script executable:
   ```bash
   chmod +x antigravity-ide-manager.sh
   ```
3. Run the tool commands (see below).

---

## Commands & Usage

### 1. `status`
Inspects your current system packages, directories, launcher integrations, and configurations.
```bash
./antigravity-ide-manager.sh status
```
*Use this to see if the standalone IDE is placed correctly, how many extensions you have, and whether there are any RPM conflicts.*

### 2. `install`
Integrates the standalone IDE with your desktop environment.
```bash
./antigravity-ide-manager.sh install
```
This performs the following:
- Creates a CLI wrapper symlink at `~/.local/bin/antigravity-ide`.
- Registers a desktop shortcut launcher in `~/.local/share/applications/antigravity-ide.desktop` (complete with icon settings and default actions).
- Registers a URL protocol handler `~/.local/share/applications/antigravity-ide-url-handler.desktop` to open files via `antigravity-ide://` protocols.
- Runs `update-desktop-database`.
- Prompts you to migrate your configurations and extensions from version 1.x.

### 3. `uninstall`
Removes desktop integrations and configurations cleanly.
```bash
./antigravity-ide-manager.sh uninstall
```
- Removes launcher entries, URL handlers, and CLI wrappers.
- Prompts whether you want to delete local configurations (`~/.antigravity-ide`) and the main binary directory (`~/.local/share/antigravity-ide`).

### 4. `migrate`
Runs the settings and extension copy process as a standalone action.
```bash
./antigravity-ide-manager.sh migrate
```
*This is safe to run multiple times: it copies files recursively and uses `--no-clobber` (`-n`) flags to ensure existing v2.x configurations are never overwritten.*

---

## Troubleshooting & Conflicts

### Resolving Command Conflicts
If the script outputs a warning that the system-wide package `antigravity` is installed, it is recommended to remove it to ensure the terminal execution uses the new local v2.x standalone wrapper:
```bash
sudo dnf remove antigravity
```

### Verifying desktop icons or handlers
After running `./antigravity-ide-manager.sh install`, verify the installation via command line:
```bash
# Verify the terminal command works and prints the correct version
antigravity-ide --version

# Verify default protocol registry
xdg-mime query default x-scheme-handler/antigravity-ide
```
