# Zellij: zjstatus bar (kanji mode chip + tabs | session ◀ git),
# Alt / cheatsheet toggle, theme generated from theme.nix.
{ pkgs, lib, ... }:
let
  c = import ../theme.nix;
  glyph = import ../glyph.nix { inherit lib; };
  modes = import ./modes.nix;

  g = lib.mapAttrs (_: glyph) {
    arrowL = "E0B2"; # pl-right_hard_divider ◀
    branch = "F062C"; # md-source_branch (same as oh-my-posh)
    sync = "F04E6"; # md-sync
    fullscreen = "F0293"; # md-fullscreen
  };

  cheatsheet = import ./cheatsheet.nix {
    inherit
      pkgs
      lib
      c
      glyph
      modes
      ;
  };

  # ── bar: kanji mode chip (zjstatus `mode_<name>`); keys live in the Alt / sheet ──
  modeLines = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      name: m: "mode_${name} \"#[bg=${c.${m.color}},fg=${c.bg},bold] ${m.kanji} \""
    ) modes
  );

  # Prints a zjstatus-formatted branch block, or nothing outside a git repo.
  # Runs in the session's start dir (zjstatus can't follow the focused pane).
  gitBranch = pkgs.writeShellScript "zellij-git-branch" ''
    branch=$(${lib.getExe pkgs.git} rev-parse --abbrev-ref HEAD 2>/dev/null) || exit 0
    printf '#[fg=${c.red}]${g.arrowL}#[bg=${c.red},fg=${c.bg},bold] ${g.branch} %s ' "$branch"
  '';

  tab =
    bg: fgc: extra:
    "#[${lib.optionalString (bg != null) "bg=${bg},"}fg=${fgc},bold] ${extra}{index} {name} ";

  layout = ''
    layout {
        default_tab_template {
            children
            pane size=1 borderless=true {
                plugin location="file:${pkgs.zjstatus}/bin/zjstatus.wasm" {
                    format_left   "{mode} {tabs}"
                    format_center ""
                    format_right  "#[fg=${c.fgDark}]{session} {command_git_branch}"
                    format_space  ""
                    border_enabled "false"
                    hide_frame_for_single_pane "false"
                    mode_default_to_mode "locked"

    ${modeLines}

                    tab_active             "${tab c.purple c.bg ""}"
                    tab_active_fullscreen  "${tab c.purple c.bg "{fullscreen_indicator} "}"
                    tab_active_sync        "${tab c.purple c.bg "{sync_indicator} "}"
                    tab_normal             "${tab null c.fgDark ""}"
                    tab_normal_fullscreen  "${tab null c.fgDark "{fullscreen_indicator} "}"
                    tab_normal_sync        "${tab null c.fgDark "{sync_indicator} "}"
                    tab_rename             "#[bg=${c.cyan},fg=${c.bg},bold] {index} {name} {floating_indicator} "
                    tab_separator          " "
                    tab_sync_indicator       "${g.sync}"
                    tab_fullscreen_indicator "${g.fullscreen}"
                    tab_floating_indicator   "⬚"
                    tab_display_count         "9"
                    tab_truncate_start_format "#[fg=${c.yellow}] ‹ +{count} "
                    tab_truncate_end_format   "#[fg=${c.yellow}] +{count} › "

                    command_git_branch_command    "${gitBranch}"
                    command_git_branch_format     "{stdout}"
                    command_git_branch_interval   "10"
                    command_git_branch_rendermode "dynamic"
                }
            }
        }
    }
  '';

  # ── theme: zellij component format, every slot from theme.nix ──────────────
  component = base: background: ''
    base "${base}"
    background "${background}"
    emphasis_0 "${c.orange}"
    emphasis_1 "${c.cyan}"
    emphasis_2 "${c.green}"
    emphasis_3 "${c.magenta}"
  '';
  themeComponents = {
    text_unselected = component c.fg c.bg;
    text_selected = component c.fg c.bgHighlight;
    ribbon_unselected = component c.fg c.surface;
    ribbon_selected = component c.bg c.purple;
    table_title = component c.purple c.bg;
    table_cell_unselected = component c.fg c.bg;
    table_cell_selected = component c.fg c.bgHighlight;
    list_unselected = component c.fg c.bg;
    list_selected = component c.fg c.bgHighlight;
    frame_unselected = component c.dim c.bg;
    frame_selected = component c.purple c.bg;
    frame_highlight = component c.orange c.bg;
    exit_code_success = component c.green c.bg;
    exit_code_error = component c.red c.bg;
  };
  players = [
    "purple"
    "blue"
    "cyan"
    "teal"
    "green"
    "yellow"
    "orange"
    "red"
    "magenta"
    "violet"
  ];
  themeKdl = ''
    themes {
        kanga {
    ${
      lib.concatStrings (
        lib.mapAttrsToList (n: body: "        ${n} {\n${body}        }\n") themeComponents
      )
    }        multiplayer_user_colors {
    ${
      lib.concatStrings (lib.imap1 (i: p: "            player_${toString i} \"${c.${p}}\"\n") players)
    }        }
        }
    }
  '';
in
{
  home.packages = [
    pkgs.zellij
    cheatsheet
  ];

  xdg.configFile = {
    "zellij/layouts/default.kdl".text = layout;
    "zellij/config.kdl".text = lib.concatStringsSep "\n" [
      (builtins.readFile ./keybinds.kdl)
      (builtins.readFile ./options.kdl)
      themeKdl
    ];
  };
}
