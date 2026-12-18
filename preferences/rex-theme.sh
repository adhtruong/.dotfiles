#!/usr/bin/env bash
# Sets Rex's dark theme to match Ghostty's Dark+ theme exactly.
#
# This can't live in pinned/com.superlogical.rex.json like the other app
# preferences in this directory: the actual color data for a custom theme
# is stored in Workspace.customThemes as a large binary blob (not a scalar
# manage-pinned.py can represent), and Workspace.darkThemeID is just a
# reference into it -- pinning the ID alone would point at a theme that
# doesn't exist on a fresh machine. Re-importing from the canonical Ghostty
# theme file is also more robust than trying to snapshot Rex's internal
# blob format, which could change between versions.
#
# client.theme.import is idempotent (confirmed live: re-running it resolves
# to the same theme ID, no duplicates) and auto-selects the imported theme,
# so this is safe to re-run and is the only step needed.
set -euo pipefail

THEME_FILE="/Applications/Ghostty.app/Contents/Resources/ghostty/themes/Dark+"

[[ -f "$THEME_FILE" ]] || {
	echo "Error: Ghostty theme file not found at $THEME_FILE (is Ghostty installed?)" >&2
	exit 1
}

client=$(rex client ls --json 2>/dev/null | python3 -c "
import json, sys
clients = json.load(sys.stdin)['clients']
app = next((c for c in clients if c.get('info', {}).get('kind') == 'app'), None)
if not app:
	sys.exit('no connected Rex app client found -- is Rex running?')
print(app['client_id'])
") || {
	echo "Error: could not find a connected Rex client" >&2
	exit 1
}

rex -C "$client" do client.theme.import path="$THEME_FILE"
echo "Rex's dark theme set to Ghostty's Dark+."
