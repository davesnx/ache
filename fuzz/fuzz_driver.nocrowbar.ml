let run ~name _f =
  Printf.eprintf
    "%s: built without crowbar (install crowbar and rebuild)\n%!"
    name;
  exit 2
