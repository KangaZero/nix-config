# Single source for the zjstatus mode chip and the Alt / cheatsheet.
#
# Attribute names match zjstatus' `mode_<name>` keys (enter_search, rename_tab,
# rename_pane — NOT entersearch/renametab, which zjstatus silently ignores).
#
#   kanji  chip label (kanji only, by design)
#   color  theme.nix slot for the chip + the cheatsheet group
#   sheet  (s keys description) — rows in the cheatsheet (omit → mode not listed)
let
  s = keys: desc: { inherit keys desc; };
in
{
  locked = {
    kanji = "錠";
    color = "purple";
  };

  normal = {
    kanji = "定";
    color = "magenta";
    sheet = [
      (s "Ctrl p" "pane mode")
      (s "Ctrl t" "tab mode")
      (s "Ctrl n" "resize mode")
      (s "Ctrl h" "move mode")
      (s "Ctrl s" "scroll mode")
      (s "Ctrl o" "session mode")
      (s "Ctrl b" "tmux mode")
      (s "Ctrl g" "lock")
    ];
  };

  pane = {
    kanji = "枠";
    color = "blue";
    sheet = [
      (s "h j k l" "focus")
      (s "n" "new pane")
      (s "d / r" "split down / right")
      (s "s" "new stacked")
      (s "x" "close")
      (s "f" "fullscreen")
      (s "w" "toggle floating")
      (s "e" "embed / float pane")
      (s "i" "pin pane")
      (s "c" "rename")
      (s "z" "toggle frames")
      (s "p" "next pane")
    ];
  };

  tab = {
    kanji = "頁";
    color = "cyan";
    sheet = [
      (s "h l" "prev / next tab")
      (s "1-9" "go to tab")
      (s "Tab" "last tab")
      (s "n" "new tab")
      (s "x" "close tab")
      (s "r" "rename")
      (s "s" "sync input")
      (s "b" "break pane out")
      (s "[ ]" "break pane left / right")
    ];
  };

  resize = {
    kanji = "整";
    color = "red";
    sheet = [
      (s "h j k l" "grow")
      (s "H J K L" "shrink")
      (s "+ -" "grow / shrink")
    ];
  };

  move = {
    kanji = "移";
    color = "teal";
    sheet = [
      (s "h j k l" "move pane")
      (s "n / Tab" "move forward")
      (s "p" "move backward")
    ];
  };

  scroll = {
    kanji = "捲";
    color = "fg";
    sheet = [
      (s "j k" "line down / up")
      (s "d u" "half page")
      (s "Ctrl f b" "page")
      (s "s" "search")
      (s "e" "edit in editor")
      (s "Ctrl c" "bottom + exit")
    ];
  };

  search = {
    kanji = "索";
    color = "yellow";
    sheet = [
      (s "n p" "next / prev match")
      (s "c" "case sensitive")
      (s "w" "wrap")
      (s "o" "whole word")
    ];
  };

  enter_search = {
    kanji = "尋";
    color = "yellow";
  };

  rename_tab = {
    kanji = "頁名";
    color = "cyan";
  };

  rename_pane = {
    kanji = "枠名";
    color = "blue";
  };

  session = {
    kanji = "期";
    color = "orange";
    sheet = [
      (s "d" "detach")
      (s "w" "session manager")
      (s "l" "layout manager")
      (s "c" "configuration")
      (s "p" "plugin manager")
      (s "s" "share")
      (s "a" "about")
      (s "q" "quit zellij")
    ];
  };

  tmux = {
    kanji = "端";
    color = "green";
    sheet = [
      (s "\" %" "split down / right")
      (s "c" "new tab")
      (s "n p" "next / prev tab")
      (s "h j k l" "focus")
      (s "z" "fullscreen")
      (s "[" "scroll mode")
      (s "d" "detach")
      (s "Ctrl b" "send Ctrl b")
    ];
  };
}
