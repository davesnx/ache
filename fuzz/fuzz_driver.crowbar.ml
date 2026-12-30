let read_file path = In_channel.with_open_bin path In_channel.input_all

let under_afl () =
  Option.is_some (Sys.getenv_opt "__AFL_SHM_ID")
  || Option.is_some (Sys.getenv_opt "__AFL_PERSISTENT")

let run_file path f =
  Printexc.record_backtrace true;
  AflPersistent.run (fun () ->
    let data = read_file path in
    try f data with
    | exn ->
      Printf.eprintf
        "CRASH (%s): %s\n%s\n%!"
        path
        (Printexc.to_string exn)
        (Printexc.get_backtrace ());
      if under_afl () then Unix.kill (Unix.getpid ()) Sys.sigabrt else raise exn)

let run ~name f =
  match Array.to_list Sys.argv with
  | [ _; path ] when String.length path > 0 && path.[0] <> '-' ->
    run_file path f
  | _ ->
    Crowbar.add_test
      ~name
      Crowbar.[ uint8; uint8; bytes ]
      (fun b0 b1 payload ->
         let hdr = Bytes.create 2 in
         Bytes.set_uint8 hdr 0 b0;
         Bytes.set_uint8 hdr 1 b1;
         f (Bytes.unsafe_to_string hdr ^ payload))
