{ inputs, ... }:
{
  programs.claude-code = {
    enable = true;

    # HM writes this to $configDir/settings.json (default ~/.claude/settings.json)
    # and injects the $schema field automatically.
    settings = builtins.fromJSON (builtins.readFile ./settings.json);

    # Attrset form: each entry links to ~/.claude/skills/<name>/, leaving unmanaged skills alone.
    skills = {
      modern-web-guidance = "${inputs.modern-web-guidance}/skills/modern-web-guidance";
      chrome-extensions = "${inputs.modern-web-guidance}/skills/chrome-extensions";
      vercel-react-best-practices = "${inputs.vercel-agent-skills}/skills/react-best-practices";
      vercel-react-view-transitions = "${inputs.vercel-agent-skills}/skills/react-view-transitions";
      vercel-composition-patterns = "${inputs.vercel-agent-skills}/skills/composition-patterns";
    };
  };
}
