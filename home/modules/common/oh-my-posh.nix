{ lib, ... }:
let
  c = import ./theme.nix;
  glyph = import ./glyph.nix { inherit lib; };

  # Nerd Fonts v3 codepoints (names from glyphnames.json). Material family for one consistent look.
  i = lib.mapAttrs (_: glyph) {
    nixos = "F313"; # linux-nixos
    nix = "F1105"; # md-nix
    cpu = "F061A"; # md-chip
    mem = "F035B"; # md-memory
    branch = "F062C"; # md-source_branch
    edit = "F03EB"; # md-pencil
    staged = "F05E0"; # md-check_circle
    stash = "F003C"; # md-archive
    shell = "F018D"; # md-console
    clock = "F0150"; # md-clock_outline
    folder = "F024B"; # md-folder
    home = "F02DC"; # md-home
    sep = "F0142"; # md-chevron_right
    root = "F140B"; # md-lightning_bolt
    key = "F0306"; # md-key
    battChg = "F0084"; # md-battery_charging
    battDis = "F12A3"; # md-battery_high
    battFull = "F0079"; # md-battery
    battAc = "F06A5"; # md-power_plug
    plRight = "E0B0"; # pl-left_hard_divider  ▶
    plLeft = "E0B2"; # pl-right_hard_divider ◀
  };

  # Filled segment: palette background, ink text.
  solid = bg: {
    background = "p:${bg}";
    foreground = "p:ink";
  };

  # NOTE: templates that start with a space use "…" — Nix ''…'' strips leading indentation.
  row1Left = [
    # Hardcoded snowflake on every host (darwin included), by choice. Auto-detect: type = "os".
    {
      type = "text";
      style = "plain";
      foreground = "p:purple";
      template = " ${i.nixos} ";
    }
    # nix-shell reports "unknown" outside `nix develop` / `nix-shell` → render nothing.
    {
      type = "nix-shell";
      style = "plain";
      foreground = "p:fgDark";
      template = ''{{ if ne .Type "unknown" }}${i.nix} {{ .Type }} {{ end }}'';
    }
    (
      {
        type = "sysinfo";
        style = "diamond";
        leading_diamond = i.plLeft;
        # divf, not div: Sprig's div is integer division (rendered "RAM: 1/15GB").
        template = " ${i.cpu} CPU: {{ round .PhysicalPercentUsed .Precision }}% | RAM: {{ printf \"%.1f\" (divf (sub .PhysicalTotalMemory .PhysicalAvailableMemory) 1073741824.0) }}/{{ printf \"%.1f\" (divf .PhysicalTotalMemory 1073741824.0) }}GB ${i.mem} ";
        options.precision = 1;
      }
      // solid "purple"
    )
    (
      {
        type = "executiontime";
        style = "diamond";
        leading_diamond = "<p:violet,p:purple>${i.plLeft}</>";
        trailing_diamond = i.plRight;
        template = " {{ .FormattedMs }} ";
        options = {
          threshold = 500;
          style = "roundrock";
        };
      }
      // solid "violet"
    )
  ];

  row1Right = [
    (
      {
        type = "git";
        style = "diamond";
        leading_diamond = i.plLeft;
        template = " {{ .HEAD }}{{ if .BranchStatus }} {{ .BranchStatus }}{{ end }}{{ if .Working.Changed }} ${i.edit} {{ .Working.String }}{{ end }}{{ if and (.Working.Changed) (.Staging.Changed) }} |{{ end }}{{ if .Staging.Changed }} ${i.staged} {{ .Staging.String }}{{ end }}{{ if gt .StashCount 0 }} ${i.stash} {{ .StashCount }}{{ end }} ";
        options.branch_icon = "${i.branch} ";
      }
      // solid "purple"
    )
    # Disables itself when no battery exists (desktop / server / most WSL).
    {
      type = "battery";
      style = "plain";
      foreground = "p:fgDark";
      # .Percentage arrives as an int in 33.4.1 (docs say float) → no printf.
      foreground_templates = [
        ''{{ if and (eq "Discharging" .State.String) (lt .Percentage 20) }}p:red{{ end }}''
      ];
      template = " {{ .Icon }}{{ .Percentage }}% ";
      options = {
        charging_icon = "${i.battChg} ";
        discharging_icon = "${i.battDis} ";
        charged_icon = "${i.battFull} ";
        not_charging_icon = "${i.battAc} ";
      };
    }
  ];

  row2 = [
    {
      type = "text";
      style = "plain";
      foreground = "p:purple";
      template = "╭─";
    }
    {
      type = "session";
      style = "plain";
      foreground = "p:purple";
      template = " {{ .UserName }}{{ if .SSHSession }}@{{ .HostName }}{{ end }} ";
    }
    (
      {
        type = "shell";
        style = "diamond";
        leading_diamond = i.plLeft;
        template = " ${i.shell} {{ .Name }} ";
      }
      // solid "purple"
    )
    (
      {
        type = "time";
        style = "diamond";
        leading_diamond = "<p:violet,p:purple>${i.plLeft}</>";
        template = " ${i.clock} {{ .CurrentDate | date .Format }} ";
        options.time_format = "15:04";
      }
      // solid "violet"
    )
    (
      {
        type = "root";
        style = "powerline";
        powerline_symbol = i.plRight;
        template = " ${i.root} root ";
      }
      // solid "red"
    )
    (
      {
        type = "path";
        style = "powerline";
        powerline_symbol = i.plRight;
        template = " ${i.folder} {{ .Path }} ";
        options = {
          style = "agnoster_full";
          home_icon = i.home;
          folder_separator_icon = " ${i.sep} ";
        };
      }
      // solid "purple"
    )
  ];

  row3 = [
    {
      type = "status";
      style = "plain";
      foreground = "p:violet";
      foreground_templates = [ "{{ if gt .Code 0 }}p:red{{ end }}" ];
      template = "╰─${i.key} 鍵{{ if gt .Code 0 }} {{ .Code }}{{ end }} ";
      options.always_enabled = true;
    }
  ];

  block = alignment: newline: segments: {
    type = "prompt";
    inherit alignment newline segments;
  };
in
{
  programs.oh-my-posh = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      version = 4;
      console_title_template = "{{ .Folder }}";
      palette = {
        inherit (c)
          purple
          violet
          red
          fgDark
          ink
          ;
      };
      # Binary is pinned by Nix; upgrade nags are noise.
      upgrade = {
        notice = false;
        auto = false;
      };
      transient_prompt = {
        foreground = "p:purple";
        background = "transparent";
        template = "${i.plRight} {{ .Folder }} ";
      };
      blocks = [
        (block "left" true row1Left)
        (block "right" false row1Right)
        (block "left" true row2)
        (block "left" true row3)
      ];
    };
  };
}
