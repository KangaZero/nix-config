# zellij-keys — the Alt / cheatsheet (floating pane → less -R).
#
# Build time: every group in modes.nix is rendered to fixed-width ANSI lines.
# Runtime: bash lays the groups out in 1/2/3 columns from the pane width.
{
  pkgs,
  lib,
  c,
  glyph,
  modes,
}:
let
  esc = glyph "1B";
  reset = "${esc}[0m";
  bold = "${esc}[1m";
  rgb =
    hex:
    lib.concatMapStringsSep ";" (o: toString (lib.fromHexString (builtins.substring o 2 hex))) [
      1
      3
      5
    ];
  fg = hex: "${esc}[38;2;${rgb hex}m";

  keyWidth = 10;
  descWidth = 24;
  width = keyWidth + descWidth;

  padRight = n: s: s + lib.fixedWidthString (lib.max 0 (n - lib.stringLength s)) " " "";
  # Kanji are 3 bytes in UTF-8 and 2 terminal cells wide.
  kanjiCells = s: lib.stringLength s / 3 * 2;

  s = keys: desc: { inherit keys desc; };

  # Binds shared by every unlocked mode (keybinds.kdl → shared_except "locked").
  anywhere = {
    kanji = "全";
    color = "purple";
    sheet = [
      (s "Alt hjkl" "focus / switch tab")
      (s "Alt n" "new pane")
      (s "Alt f" "toggle floating")
      (s "Alt [ ]" "swap layout")
      (s "Alt i o" "move tab left / right")
      (s "Alt + -" "resize")
      (s "Alt p" "group pane")
      (s "Alt /" "this cheatsheet")
      (s "Ctrl q" "quit")
    ];
  };

  order = [
    "normal"
    "pane"
    "tab"
    "resize"
    "move"
    "scroll"
    "search"
    "session"
    "tmux"
  ];
  groups = [ (anywhere // { name = "anywhere"; }) ] ++ map (n: modes.${n} // { name = n; }) order;

  renderGroup =
    g:
    let
      color = c.${g.color};
      headerCells = kanjiCells g.kanji + 1 + lib.stringLength g.name;
      header =
        "${fg color}${bold}${g.kanji} ${g.name}${reset}"
        + lib.fixedWidthString (width - headerCells) " " "";
      row =
        r:
        "${fg color}${bold}${padRight keyWidth r.keys}${reset}"
        + "${fg c.fg}${padRight descWidth r.desc}${reset}";
    in
    [ header ] ++ map row g.sheet;

  rendered = map renderGroup groups;
  lines = lib.concatLists rendered;
  lens = map lib.length rendered;
  starts = lib.foldl' (acc: n: acc ++ [ (lib.last acc + n) ]) [ 0 ] (lib.init lens);
  bashArray = xs: "(${lib.concatMapStringsSep " " lib.escapeShellArg (map toString xs)})";

  title = "${fg c.purple}${bold}鍵 zellij keys${reset}${fg c.fgDark}   starts locked · Ctrl g unlocks · Alt / or q closes${reset}";
in
pkgs.writeShellApplication {
  name = "zellij-keys";
  runtimeInputs = [
    pkgs.less
    pkgs.ncurses
    pkgs.procps
  ];
  text = ''
    # ── toggle ───────────────────────────────────────────────────────────
    # Alt / always spawns a new pane (zellij can't close a pane by name), so the
    # new instance closes the open one instead: kill its process group (bash +
    # less) and exit. close_on_exit then removes both panes.
    pidfile="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/zellij-keys-''${ZELLIJ_SESSION_NAME:-none}.pid"
    if [[ -f $pidfile ]]; then
      open_pid=$(<"$pidfile")
      # Guard against a recycled PID: only kill if it is still zellij-keys.
      if [[ $(ps -o args= -p "$open_pid" 2>/dev/null) == *zellij-keys* ]]; then
        kill -TERM -- "-$open_pid" 2>/dev/null || kill -TERM "$open_pid" 2>/dev/null || true
        rm -f "$pidfile"
        exit 0
      fi
    fi
    echo "$$" >"$pidfile"
    trap 'rm -f "$pidfile"' EXIT

    # ── layout ───────────────────────────────────────────────────────────
    lines=${bashArray lines}
    starts=${bashArray starts}
    lens=${bashArray lens}
    width=${toString width}
    gap="   "

    cols=$(tput cols 2>/dev/null || echo 80)
    if ((cols >= 3 * width + 2 * ''${#gap})); then n=3
    elif ((cols >= 2 * width + ''${#gap})); then n=2
    else n=1
    fi
    blank=$(printf '%*s' "$width" "")

    render() {
      printf '%s\n\n' ${lib.escapeShellArg title}
      local i j r h line
      for ((i = 0; i < ''${#starts[@]}; i += n)); do
        h=0
        for ((j = i; j < i + n && j < ''${#starts[@]}; j++)); do
          ((lens[j] > h)) && h=''${lens[j]}
        done
        for ((r = 0; r < h; r++)); do
          line=""
          for ((j = i; j < i + n && j < ''${#starts[@]}; j++)); do
            if ((r < lens[j])); then line+="''${lines[starts[j] + r]}$gap"
            else line+="$blank$gap"
            fi
          done
          printf '%s\n' "$line"
        done
        printf '\n'
      done
    }

    # -K: Ctrl c quits too.
    render | less -R -S -K --mouse -Ps' keys · / search · q or Alt / close '
  '';
}
