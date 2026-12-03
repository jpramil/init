#!/bin/bash
# This init script is used for:
# - Defining personal keyboard shortcuts for VS Code.
# - Enforcing dark mode in VS Code, regardless of system/browser settings.
# - Disabling paste pop-ups (paste selector + multi-line terminal warning).
# - Installing Claude Code and pre-configuring its permissions globally.
# - Installing and configuring tools like nbstripout
#
# Expected parameters: None
# Assumptions:
# - Python environment with `pip` is already available for installing packages.
#
# Usage:
# Simply run this script to set up your environment with the necessary configurations and tools.

# ----------------------------------------------------------------------------
# VS Code configuration
# ----------------------------------------------------------------------------

# Define the configuration directory for VS Code
VSCODE_CONFIG_DIR="$HOME/.local/share/code-server/User"
# Create the configuration directory if necessary
mkdir -p "$VSCODE_CONFIG_DIR"

# User settings file
SETTINGS_FILE="$VSCODE_CONFIG_DIR/settings.json"
# Enable dark mode by default + disable paste pop-ups
echo '{
    "workbench.colorTheme": "Default Dark Modern",
    "editor.pasteAs.enabled": false,
    "terminal.integrated.enableMultiLinePasteWarning": "never"
}' > "$SETTINGS_FILE"

# Keybindings file
KEYBINDINGS_FILE="$VSCODE_CONFIG_DIR/keybindings.json"
# Add shortcuts for duplicating, deleting lines, and navigating tabs
echo '[
    {
        "key": "ctrl+shift+d",
        "command": "editor.action.duplicateSelection"
    },
    {
        "key": "ctrl+d",
        "command": "editor.action.deleteLines",
        "when": "editorTextFocus"
    },
    {
        "key": "ctrl+alt+left",
        "command": "workbench.action.previousEditor"
    },
    {
        "key": "ctrl+alt+right",
        "command": "workbench.action.nextEditor"
    },
    {
        "key": "ctrl+q",
        "command": "workbench.action.closeActiveEditor"
    },
    {
        "key": "ctrl+l",
        "command": "expandLineSelection",
        "when": "editorTextFocus"
    },
    {
        "key": "ctrl+numpad2",
        "command": "workbench.action.terminal.focus"
    },
    {
        "key": "ctrl+alt+down",
        "command": "workbench.action.terminal.focusNext"
    },
    {
        "key": "ctrl+numpad8",
        "command": "workbench.action.focusActiveEditorGroup"
    },
    {
        "key": "ctrl+numpad4",
        "command": "workbench.files.action.focusFilesExplorer"
    }
]' > "$KEYBINDINGS_FILE"

# ----------------------------------------------------------------------------
# Node + Claude Code
# ----------------------------------------------------------------------------

echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc
curl -fsSL https://claude.ai/install.sh | bash
echo "Claude Code version: $(claude --version)"

# ----------------------------------------------------------------------------
# Claude Code permissions (global - applies to every session, any repo)
# ----------------------------------------------------------------------------

# Read the subscription token from Vault in every new terminal (an export here
# would die with this script). No vault CLI in the image: use the HTTP API with
# the VAULT_* variables injected by Onyxia. Expects a secret "claude" with a key
# CLAUDE_CODE_OAUTH_TOKEN in your Vault space (generated with `claude setup-token`).
cat >> ~/.bashrc <<'EOF'
export CLAUDE_CODE_OAUTH_TOKEN="$(curl -fsS -H "X-Vault-Token: $VAULT_TOKEN" \
    "$VAULT_ADDR/v1/${VAULT_MOUNT:-onyxia-kv}/data/$VAULT_TOP_DIR/claude" 2>/dev/null \
    | jq -r '.data.data.CLAUDE_CODE_OAUTH_TOKEN // empty' | tr -d '[:space:]')"
EOF

# Skip the first-run onboarding screens (otherwise Claude Code asks to log in)
if [ -f "$HOME/.claude.json" ]; then
    jq '.hasCompletedOnboarding = true' "$HOME/.claude.json" > /tmp/claude.json && mv /tmp/claude.json "$HOME/.claude.json"
else
    echo '{"hasCompletedOnboarding": true}' > "$HOME/.claude.json"
fi

mkdir -p "$HOME/.claude"
cat > "$HOME/.claude/settings.json" <<'EOF'
{
    "permissions": {
        "allow": [
            "Bash(git status)",
            "Bash(git diff:*)",
            "Bash(git log:*)",
            "Bash(git add:*)",
            "Bash(ls:*)",
            "Bash(cat:*)",
            "Bash(python:*)",
            "Bash(pytest:*)",
            "Bash(ruff:*)",
            "Bash(uv:*)",
            "Bash(pip:*)",
            "Read(*)",
            "Edit(*)"
        ],
        "deny": [
            "Bash(rm -rf:*)",
            "Bash(git push:*)"
        ]
    }
}
EOF
echo "Wrote global Claude Code permissions to ~/.claude/settings.json"

echo "Done! Run 'claude' to start."
# ----------------------------------------------------------------------------
# Extensions VS Code (Open VSX)
# ----------------------------------------------------------------------------
  
EXTENSIONS=(
    mechatroner.rainbow-csv
    janisdd.vscode-edit-csv
    AykutSarac.jsoncrack-vscode
    redhat.vscode-yaml
    tamasfe.even-better-toml
    dvirtz.parquet-viewer
    pomdtr.excalidraw-editor
    anthropic.claude-code
  )

  for ext in "${EXTENSIONS[@]}"; do
    code-server --install-extension "$ext" || echo "Échec de l'installation : 
  $ext"
  done



# ----------------------------------------------------------------------------
# Other tools
# ----------------------------------------------------------------------------

# Install tmux
sudo apt-get update && sudo apt-get install -y tmux

# echo "Running nbstripout --install..."
# cd $HOME/work/$repo_name && nbstripout --install

echo "Personal init done."



