# glyph "F1105" → the Nerd Font character U+F1105.
#
# Why: Nix strings have no \u escape, so glyphs used to be pasted as raw
# private-use characters — invisible in diffs and silently stripped by
# editors/clipboards (see zellij.nix mode icons). Writing the codepoint keeps
# configs readable and lossless. JSON *does* have \u escapes, so we build one
# (as a UTF-16 surrogate pair above U+FFFF) and let builtins.fromJSON decode it.
#
# Usage: let glyph = import ./glyph.nix { inherit lib; }; in glyph "F313"
{ lib }:
hex:
let
  cp = lib.fromHexString hex;
  u = n: "\\u" + lib.fixedWidthString 4 "0" (lib.toLower (lib.toHexString n));
  escaped =
    if cp < 65536 then
      u cp
    else
      let
        v = cp - 65536;
      in
      u (55296 + v / 1024) + u (56320 + lib.mod v 1024);
in
builtins.fromJSON ''"${escaped}"''
