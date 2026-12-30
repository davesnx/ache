open Fuzz_targets

let read_file path = In_channel.with_open_bin path In_channel.input_all

let target_of_name = function
  | "http" -> Fuzz_http.run
  | "ws" -> Fuzz_ws.run
  | "tls" -> Fuzz_tls.run
  | other ->
    Printf.eprintf "Unknown target %S (expected http, ws, or tls)\n%!" other;
    exit 2

let collect_files path =
  if Sys.is_directory path
  then
    Sys.readdir path
    |> Array.to_list
    |> List.sort String.compare
    |> List.filter_map (fun name ->
      if name = "README.txt" || (String.length name > 0 && name.[0] = '.')
      then None
      else
        let full = Filename.concat path name in
        if Sys.is_directory full then None else Some full)
  else [ path ]

let run_target name paths =
  let fn = target_of_name name in
  let files = List.concat_map collect_files paths in
  if files = []
  then (
    Printf.eprintf "No corpus files found for target %s\n%!" name;
    exit 2);
  List.iter
    (fun file ->
       let data = read_file file in
       try fn data with
       | exn ->
         Printf.eprintf
           "FAIL [%s] %s: %s\n%s\n%!"
           name
           file
           (Printexc.to_string exn)
           (Printexc.get_backtrace ());
         exit 1)
    files;
  Printf.printf "ok %s: %d corpus inputs\n%!" name (List.length files)

let () =
  Printexc.record_backtrace true;
  match Array.to_list Sys.argv with
  | [ _; "--all"; dir ] ->
    List.iter
      (fun name -> run_target name [ Filename.concat dir name ])
      [ "http"; "ws"; "tls" ]
  | _ :: target :: (_ :: _ as paths) -> run_target target paths
  | _ ->
    Printf.eprintf
      "Usage:\n\
      \  run_corpus.exe --all <corpus_dir>\n\
      \  run_corpus.exe <http|ws|tls> <file_or_dir>...\n\
       %!";
    exit 2
