eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH=$HOME/bin:$HOME/.local/bin:$HOME/go/bin:$HOME/.cargo/bin:/usr/local/bin:$PATH

# Added by Obsidian
export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"

# Rex's CLI ships inside its versioned app bundle, not /Applications/Rex.app
# (that's the GUI app binary, a different executable). The "Current" segment
# is a symlink Rex itself keeps pointed at the newest installed version, so
# this keeps resolving across updates with no wrapper script needed.
export PATH="$PATH:$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
