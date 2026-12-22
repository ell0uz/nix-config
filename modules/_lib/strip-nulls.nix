# Recursively remove null attributes and empty nested attrsets (preserving derivations).
lib:
let
  stripNulls =
    x:
    if lib.isAttrs x && !(lib.isDerivation x) then
      let
        mapped = lib.mapAttrs (_: stripNulls) (lib.filterAttrs (_: v: v != null) x);
      in
      lib.filterAttrs (_: v: !(lib.isAttrs v && !(lib.isDerivation v) && v == { })) mapped
    else if lib.isList x then
      map stripNulls x
    else
      x;
in
stripNulls
