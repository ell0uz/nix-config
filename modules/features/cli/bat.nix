# bat (cat clone with syntax highlighting) aspect
{ config, lib, ... }:
let
  flakeConfig = config;
  themeName = "dendrix";

  renderTmTheme =
    c:
    let
      h = n: "#${c.${n}}";
    in
    ''
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
        <dict>
          <key>name</key>
          <string>${themeName}</string>
          <key>settings</key>
          <array>
            <dict>
              <key>settings</key>
              <dict>
                <key>background</key>
                <string>${h "base00"}</string>
                <key>foreground</key>
                <string>${h "base05"}</string>
                <key>caret</key>
                <string>${h "base05"}</string>
                <key>invisibles</key>
                <string>${h "base03"}</string>
                <key>lineHighlight</key>
                <string>${h "base01"}</string>
                <key>selection</key>
                <string>${h "base02"}</string>
                <key>gutterForeground</key>
                <string>${h "base03"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Comment</string>
              <key>scope</key>
              <string>comment, punctuation.definition.comment</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base03"}</string>
                <key>fontStyle</key>
                <string>italic</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>String</string>
              <key>scope</key>
              <string>string, constant.other.symbol</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0B"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Constant</string>
              <key>scope</key>
              <string>constant.numeric, constant.language, constant.character, constant.other</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base09"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Variable</string>
              <key>scope</key>
              <string>variable, support.variable</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base08"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Keyword</string>
              <key>scope</key>
              <string>keyword, storage.type, storage.modifier</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0E"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Operator</string>
              <key>scope</key>
              <string>keyword.operator, punctuation</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0C"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Function</string>
              <key>scope</key>
              <string>entity.name.function, meta.function-call, support.function</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0D"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Type / Class</string>
              <key>scope</key>
              <string>entity.name.type, entity.name.class, entity.other.inherited-class, support.type, support.class</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0A"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Tag</string>
              <key>scope</key>
              <string>entity.name.tag</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base08"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Attribute</string>
              <key>scope</key>
              <string>entity.other.attribute-name</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0A"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Parameter</string>
              <key>scope</key>
              <string>variable.parameter</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base05"}</string>
                <key>fontStyle</key>
                <string>italic</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Invalid</string>
              <key>scope</key>
              <string>invalid, invalid.deprecated</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base00"}</string>
                <key>background</key>
                <string>${h "base08"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Inserted</string>
              <key>scope</key>
              <string>markup.inserted</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0B"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Deleted</string>
              <key>scope</key>
              <string>markup.deleted</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base08"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Changed</string>
              <key>scope</key>
              <string>markup.changed</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0A"}</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Heading</string>
              <key>scope</key>
              <string>markup.heading, entity.name.section</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0D"}</string>
                <key>fontStyle</key>
                <string>bold</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Bold</string>
              <key>scope</key>
              <string>markup.bold</string>
              <key>settings</key>
              <dict>
                <key>fontStyle</key>
                <string>bold</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Italic</string>
              <key>scope</key>
              <string>markup.italic</string>
              <key>settings</key>
              <dict>
                <key>fontStyle</key>
                <string>italic</string>
              </dict>
            </dict>
            <dict>
              <key>name</key>
              <string>Markup Raw</string>
              <key>scope</key>
              <string>markup.inline.raw, markup.fenced_code</string>
              <key>settings</key>
              <dict>
                <key>foreground</key>
                <string>${h "base0B"}</string>
              </dict>
            </dict>
          </array>
        </dict>
      </plist>
    '';
in
{
  flake.wrappers.bat =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.bat ];

      preBakeCache = true;

      settings = {
        style = "numbers,changes,header";
        theme = themeName;
        italic-text = "always";
        paging = "auto";
      };

      themes.${themeName} = lib.mkDefault (
        pkgs.writeTextDir "${themeName}.tmTheme" (renderTmTheme flakeConfig.dendrix.colors)
      );
    };

  flake.modules.homeManager.bat =
    { osConfig, pkgs, ... }:
    {
      imports = [ flakeConfig.flake.wrappers.bat.install ];

      wrappers.bat = {
        enable = true;
        themes.${themeName} = pkgs.writeTextDir "${themeName}.tmTheme" (
          renderTmTheme osConfig.dendrix.colors
        );
      };
    };
}
