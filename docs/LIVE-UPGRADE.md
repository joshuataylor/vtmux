# Live upgrades

Swap the `vtmux` binary under a running server without closing shells, editors, or builds. Clients stay attached and scrollback comes along.

## Usage

- **In-place package managers (APT, Copr):**
  ```sh
  vtmux vtmux-upgrade
  ```
- **Versioned binary paths (Homebrew, mise, Nix):** pass the new binary with `-b`:
  ```sh
  brew upgrade vtmux && vtmux vtmux-upgrade -b "$(brew --prefix vtmux)/bin/vtmux"
  mise upgrade github:martintrojer/vtmux && vtmux vtmux-upgrade -b "$(mise which vtmux)"
  ```
  If linked as `tmux`, update the symlink and run `tmux vtmux-upgrade -b <new-binary>`.

## How it behaves

- **Speed:** Between builds with the same Ghostty patch stack, 10 panes with 100k lines each move in under a second. An upgrade across a Ghostty pin uses the row format and takes about 10 s for 10 panes of 100k lines.
- **Default binary path:** Without `-b`, `vtmux-upgrade` uses the path the server started from, or—when the client's protocol differs from the server's—the client's own binary.
- **Exit status:**
  - `0` — upgraded.
  - `1` — not upgraded (the server keeps running as it was).
  - `2` — upgraded without a part that did not read (`stderr` says which).
- **Dry-run check and trust model:** The new binary must prove it read the server's state before taking over, so `-b` naming an unrelated executable (a typo'd `/bin/echo`, a script) is refused with exit `1`. The digest is a compatibility check, not authentication or sandboxing: the dry run executes `-b` as you, so name only binaries you trust.
- **Downgrades:** Live-downgrading to an earlier release works the same way (`-b /path/to/older/vtmux`).
- **Across reboots:** Saving sessions across a reboot is a plugin's job: `tmux-resurrect` and `tmux-continuum` work on vtmux as on tmux, and saves move both ways.
