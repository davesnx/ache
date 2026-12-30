let certs = Ache_test_certs.generate ()
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))

let feed st data =
  match Tls.Engine.handle_tls st data with
  | Ok (st, _, `Response r, `Data d) -> st, r, d
  | Error (f, _) -> failwith (Format.asprintf "tls failure: %a" Tls.Engine.pp_failure f)

let rec handshake ~into ~back data =
  let into, reply, _ = feed into data in
  match reply with
  | Some r -> let back, into = handshake ~into:back ~back:into r in into, back
  | None -> into, back

let chunk = int_of_string (try Sys.getenv "CHUNK" with Not_found -> "16384")
let body = int_of_string (try Sys.getenv "BODY" with Not_found -> "65536")
let iters = int_of_string (try Sys.getenv "ITERS" with Not_found -> "200")

let split s =
  let rec go off acc =
    if off >= String.length s then List.rev acc
    else
      let n = min chunk (String.length s - off) in
      go (off + n) (String.sub s off n :: acc)
  in
  go 0 []

let pieces n =
  let rec go n acc =
    if n = 0 then List.rev acc
    else let k = min 16384 n in go (n - k) (String.init k (fun i -> Char.chr ((i * 7 + n) land 255)) :: acc)
  in
  go n []

type site = { mutable count : int; mutable words : int }

let sites : (string, site) Hashtbl.t = Hashtbl.create 16
let phase = ref ""

let loc bt =
  let slots = Printexc.backtrace_slots bt in
  match slots with
  | None -> "?"
  | Some a ->
    let buf = Buffer.create 64 in
    let n = ref 0 in
    Array.iter
      (fun s ->
         if !n < 3 then
           match Printexc.Slot.location s with
           | Some l when not (String.ends_with ~suffix:"probe.ml" l.filename) ->
             incr n;
             Buffer.add_string buf
               (Printf.sprintf "%s:%d " (Filename.basename l.filename) l.line_number)
           | _ -> ())
      a;
    Buffer.contents buf

let totals : (string, float * float) Hashtbl.t = Hashtbl.create 4

let track (info : Gc.Memprof.allocation) =
  if !phase <> "" then begin
    let small, large = Option.value ~default:(0., 0.) (Hashtbl.find_opt totals !phase) in
    let w = float info.size in
    Hashtbl.replace totals !phase
      (if info.size > 256 then small, large +. w else small +. w, large);
    if info.size > 256 then begin
      let key = !phase ^ " " ^ loc info.callstack in
      let s = match Hashtbl.find_opt sites key with
        | Some s -> s | None -> let s = { count = 0; words = 0 } in Hashtbl.add sites key s; s in
      s.count <- s.count + 1;
      s.words <- s.words + info.size
    end
  end;
  None

let () =
  let client_config =
    let suite version c =
      match Tls.Config.client ~authenticator:(fun ?ip:_ ~host:_ _ -> Ok None)
              ~version ?signature_algorithms:(if fst version = `TLS_1_3 then None else Some [ `ECDSA_SECP256R1_SHA256 ])
              ~ciphers:(if fst version = `TLS_1_3 then [ c; `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 ] else [ c ]) () with
      | Ok c -> c
      | Error (`Msg m) -> failwith m
    in
    match Sys.getenv_opt "CIPHER" with
    | None -> Ache_test_certs.client_config certs
    | Some "chacha13" -> suite (`TLS_1_3, `TLS_1_3) `CHACHA20_POLY1305_SHA256
    | Some "aes256gcm13" -> suite (`TLS_1_3, `TLS_1_3) `AES_256_GCM_SHA384
    | Some "ccm13" -> suite (`TLS_1_3, `TLS_1_3) `AES_128_CCM_SHA256
    | Some "gcm12" -> suite (`TLS_1_2, `TLS_1_2) `ECDHE_ECDSA_WITH_AES_256_GCM_SHA384
    | Some "chacha12" -> suite (`TLS_1_2, `TLS_1_2) `ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256
    | Some "cbc12" -> suite (`TLS_1_2, `TLS_1_2) `ECDHE_ECDSA_WITH_AES_128_CBC_SHA256
    | Some c -> failwith ("unknown CIPHER " ^ c)
  in
  let cstate, hello = Tls.Engine.client (Tls.Config.peer client_config localhost) in
  let sstate =
    Tls.Engine.server
      (match Tls.Config.server ~version:(`TLS_1_0, `TLS_1_3) ~ciphers:(Tls.Config.Ciphers.default @ [ `ECDHE_ECDSA_WITH_AES_128_CBC_SHA256; `ECDHE_ECDSA_WITH_AES_128_CBC_SHA ])
               ~certificates:(`Single ([ certs.certificate ], certs.key)) () with
       | Ok c -> c
       | Error (`Msg m) -> failwith m)
  in
  let sstate, cstate = handshake ~into:sstate ~back:cstate hello in
  (match Tls.Engine.epoch sstate with
   | Ok e -> Format.printf "version=%a cipher=%a\n%!" Tls.Core.pp_tls_version e.protocol_version
               Tls.Ciphersuite.pp_ciphersuite e.ciphersuite
   | Error () -> ());
  let payload = pieces body in
  let expected = String.concat "" payload in
  let cstate = ref cstate and sstate = ref sstate in
  let records = ref 0 in
  let _ = Gc.Memprof.start ~sampling_rate:1.0 ~callstack_size:32
      { Gc.Memprof.null_tracker with alloc_minor = track; alloc_major = track } in
  for _ = 1 to iters do
    let got = Buffer.create body in
    ignore (Sys.opaque_identity (ref ()));
    phase := "send";
    let c, wire = Option.get (Tls.Engine.send_application_data !cstate payload) in
    phase := "";
    cstate := c;
    records := !records + (String.length wire + 16405) / 16406;
    let chunks = split wire in
    List.iter (fun d ->
        phase := "recv";
        let s, _, data = feed !sstate d in
        phase := "";
        Option.iter (Buffer.add_string got) data;
        sstate := s) chunks;
    assert (Buffer.contents got = expected)
  done;
  Gc.Memprof.stop ();
  let n = float iters in
  Printf.printf "body=%d chunk=%d records/iter=%d\n" body chunk (!records / iters);
  List.iter (fun p ->
      let small, large = Option.value ~default:(0., 0.) (Hashtbl.find_opt totals p) in
      Printf.printf "%s per iteration: words<=256: %.0f  words>256: %.0f (%.1f KiB)\n" p
        (small /. n) (large /. n) (large *. 8. /. 1024. /. n))
    [ "send"; "recv" ];
  print_endline "allocations > 256 words, per iteration (count, KiB), by site:";
  Hashtbl.fold (fun k v acc -> (k, v) :: acc) sites []
  |> List.sort compare
  |> List.iter (fun (k, v) ->
      Printf.printf "  %6.2f x %7.1f KiB  %s\n" (float v.count /. n)
        (float v.words *. 8. /. 1024. /. n) k)
