# Launcher

A small application launcher for Linux (Wayland) and macOS, written in
[Blood](https://github.com/anomalyco/blood). It also answers the `-dmenu` calls that
scripts make to Rofi.

Blood is pre-alpha and may break compatibility in any release, so `package.blood` pins
version 0.0.29. The macOS build has not been run yet.

## Run

On Linux x86-64 with Nix, `shell.nix` provides the compiler, clang and wgpu-native. On
macOS 15+ (Apple Silicon), install Blood and the Xcode Command Line Tools and run the
command inside the quotes directly.

```sh
nix-shell --run "blood build launcher.main -o launcher"
./launcher
```

| Call | Does |
|---|---|
| `launcher`, `launcher -show drun` | lists `.desktop` entries on Linux, `.app` bundles on macOS |
| `launcher -dmenu [-p PROMPT] [-format i\|s] [-no-custom]` | picks a line from stdin; exits 1 on Escape |

`-i` and `-theme FILE` are accepted and ignored: matching never depends on case, and
colors come from the configuration below.

Type to fuzzy-search. Use Up/Down to select, Enter to open, Escape to quit, or click a
result. Successful launches close the launcher; failures are shown in the window.
Applications start without a shell. The launcher runs on demand, with no background
service; restart it to refresh the list.

Applications started most often come first, and win ties while searching. The counts live
in `$XDG_STATE_HOME/launcher/launches` (`~/.local/state` by default); delete the file to
reset them.

With an empty search field, the arrow keys switch lists:

- Left: clipboard history, newest first; Enter copies the entry. It needs
  [cliphist](https://github.com/sentriz/cliphist) recording the clipboard and `wl-copy`, so it
  works only on Wayland.
- Right: favorites. Ctrl+D adds the selected application or removes it, and `★` marks favorites
  among all applications. They live in `$XDG_STATE_HOME/launcher/favorites`, one ID per line.

On Linux the icon theme comes from `~/.config/gtk-3.0/settings.ini`. On macOS the
launcher scans `/Applications` and `$HOME/Applications`, and converts bundle icons with
`sips` into `$XDG_CACHE_HOME/launcher/icons` (`~/.cache` by default). Missing or
unsupported icons show a placeholder.

## Check

```sh
nix-shell --run "blood check && blood test"
```

## Configuration

Read at startup from `$XDG_CONFIG_HOME/launcher/config` when XDG_CONFIG_HOME
is absolute, otherwise `$HOME/.config/launcher/config`. Copy `config/config`
there to customize:

```text
roundEdges: true
```

Set `false` for square window corners; `true` (default) uses a 16-pixel radius.
The format is one `key: value` per line with optional `#` comments, not full YAML.
Missing files use defaults; invalid settings report an error in the terminal
and use defaults. Restart after editing.

Light or dark is read once at startup: from the system appearance on macOS, and from
`gtk-application-prefer-dark-theme` in `~/.config/gtk-3.0/settings.ini` on Linux.
Defaults are [Catppuccin](https://catppuccin.com/palette/) Mocha for dark and Latte
for light; without a system setting the launcher is dark. Override any colors:

```text
dark.background: #1e1e2e
dark.foreground: #cdd6f4
dark.accent: #89b4fa
light.background: #eff1f5
light.foreground: #4c4f69
light.accent: #1e66f5
```

Colors must be unquoted `#RRGGBB` values (case insensitive). Background controls
the panel, foreground controls normal text, and accent controls selection and
focus. Input surfaces and hover states are derived from this palette.
Missing or invalid colors retain that appearance's default for that color; invalid
colors also log a warning. Unknown keys, duplicates, or malformed lines reject the
configuration and restore all defaults. Custom colors are used as supplied; choose
contrasting foreground/background colors. The complete example is `config/config`.

## Install with Nix

On Linux x86-64, add the flake to your inputs and install
`inputs.launcher.packages.x86_64-linux.default`:

```nix
launcher = {
  url = "github:0x0bsod/launcher";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

After changing `package.lock`, update `outputHash` in `nix/package.nix`.

## Install as a macOS app

From this repository:

```sh
./scripts/install.sh
```

This builds a release binary and installs an ad-hoc-signed bundle at
`/Applications/Launcher.app`. It refuses to overwrite an existing application.
Move an old installation aside before updating. If /Applications is not writable,
use `./scripts/install.sh "$HOME/Applications"` and adjust the shortcut path below.
To only build the bundle, run `./scripts/package.sh`;
the result is `target/bundle/Launcher.app`. Signing is local, not notarization
for distribution.

### Option+Space with AeroSpace

Add this to your AeroSpace configuration (inside the existing binding table):

```toml
[mode.main.binding]
alt-space = 'exec-and-forget /usr/bin/open /Applications/Launcher.app'
```

Add this at the top level so the launcher floats rather than being tiled:

```toml
[[on-window-detected]]
if.app-id = 'io.github.0x0bsod.launcher'
run = 'layout floating'
```

This uses [AeroSpace's binding and window callback support](https://nikitabobko.github.io/AeroSpace/guide.html).
The launcher exits on Escape or successful launch, and the shortcut opens it again.
AeroSpace must be running; there is no launcher background process.

For this machine's Nix-managed AeroSpace configuration, apply the prepared source
patch instead of editing the generated `~/.aerospace.toml`:

```sh
git -C "$HOME/Projects/github.com/0x0bsod/nix" apply --check "$PWD/packaging/aerospace.nix.patch"
git -C "$HOME/Projects/github.com/0x0bsod/nix" apply "$PWD/packaging/aerospace.nix.patch"
```

Run your normal nix-darwin rebuild, then `aerospace reload-config`.
Test Option+Space, type a query, press Escape, and press Option+Space again.
