# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Reads share/extensions.tsv and share/themes.tsv, the catalogs shared with the
# Bash installer, so both paths offer the same packs, pins and themes.
{ lib }:
let
  readTable =
    file:
    map (lib.splitString "\t") (
      lib.filter (line: line != "" && !lib.hasPrefix "#" line) (
        lib.splitString "\n" (builtins.readFile file)
      )
    );

  packRank = {
    essential = 1;
    comfort = 2;
    full = 3;
  };

  extensions = map (columns: {
    id = builtins.elemAt columns 0;
    pack = builtins.elemAt columns 1;
    kind = builtins.elemAt columns 2;
    source = builtins.elemAt columns 3;
    version = builtins.elemAt columns 4;
    pin = builtins.elemAt columns 5;
    requires =
      let
        value = builtins.elemAt columns 6;
      in
      if value == "-" then [ ] else lib.splitString "," value;
  }) (readTable ../share/extensions.tsv);

  themes = map (columns: {
    id = builtins.elemAt columns 0;
    preset = builtins.elemAt columns 1;
    needsFont = builtins.elemAt columns 2 == "yes";
    # Former theme ids that now mean this one (icons, brackets -> minimal).
    formerIds =
      let
        value = builtins.elemAt columns 3;
      in
      if value == "-" then [ ] else lib.splitString "," value;
  }) (readTable ../share/themes.tsv);
in
{
  inherit extensions packRank;

  extensionIds = map (e: e.id) extensions;
  themeIds = map (t: t.id) themes;
  themeById = id: lib.findFirst (t: t.id == id) null themes;
  formerThemeIds = lib.concatMap (t: t.formerIds) themes;
  # The current id for a theme id or a former one.
  canonicalTheme =
    id: (lib.findFirst (t: t.id == id || builtins.elem id t.formerIds) { inherit id; } themes).id;

  # "individual" extensions are never part of a pack.
  packExtensions =
    pack:
    map (e: e.id) (
      lib.filter (e: e.pack != "individual" && packRank.${e.pack} <= packRank.${pack}) extensions
    );

  # Adds dependencies and returns the catalog entries in load order.
  resolve =
    ids:
    let
      withDeps = lib.unique (
        ids
        ++ lib.concatMap (id: (lib.findFirst (e: e.id == id) { requires = [ ]; } extensions).requires) ids
      );
    in
    lib.filter (e: builtins.elem e.id withDeps) extensions;
}
