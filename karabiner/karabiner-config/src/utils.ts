import { execFileSync } from "node:child_process";
import {
  type FromKeyParam,
  ifVar,
  type LayerKeyParam,
  layer,
  map,
  mapDoubleTap,
  to$,
} from "karabiner.ts";

function toLink(link: string, alias = "") {
  return to$(`~/bin/find-or-open-tab ${link} ${alias}`);
}

// Run Lua in Hammerspoon over IPC (~10ms; `open hammerspoon://` is ~50ms).
// -q: Hammerspoon sends every print() to each non-quiet hs client, and one that
// died (e.g. timed out; pruned only every 60s) makes the print, and so the
// command, fail. Quiet clients are skipped. Lua must not contain single quotes.
function toHammerspoon(lua: string) {
  return to$(`/opt/homebrew/bin/hs -q -c '${lua}'`);
}

// App name → bundle ID, resolved at build time. Bundle IDs are what end up in
// karabiner.json: stable across renames ("Visual Studio Code" runs as "Code")
// and a fast lookup in Hammerspoon. Falls back to the name if not installed.
function bundleId(appName: string) {
  try {
    return execFileSync("osascript", ["-e", `id of app "${appName}"`], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
    }).trim();
  } catch {
    console.warn(`⚠ ${appName} is not installed; using its name`);
    return appName;
  }
}

export function toFocusApp(appName: string) {
  return toHammerspoon(`focusApp([[${bundleId(appName)}]])`);
}

export type Direction = "left" | "right" | "up" | "down";

export function toFocusWindow(direction: Direction) {
  return toHammerspoon(`focusWindow("${direction}")`);
}

export function toFocusMonitor(which: "next" | "previous") {
  return toHammerspoon(`focusMonitor("${which}")`);
}

export function mapToLink(key: FromKeyParam, link: string, alias = "") {
  return map(key).to(toLink(link, alias));
}

export function rectangle(key: FromKeyParam, name: string) {
  return map(key).to$(`open -g rectangle://execute-action?name=${name}`);
}

export function ifLayer() {
  return ifVar("__layer", 1);
}

export function createLayer(key: LayerKeyParam) {
  return layer(key)
    .modifiers("control")
    .configKey((v) => v.toIfAlone(key, "left_control"), false);
}

export function doubleTap(key: LayerKeyParam, delay = 250) {
  return mapDoubleTap(key, delay);
}
