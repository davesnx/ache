module T = Ache.Ache_private.Server_timeouts

let seconds = Alcotest.(option (float 0.))

let test_defaults () =
  Alcotest.check seconds "idle" (Some 60.) T.default_idle;
  Alcotest.check seconds "head" (Some 30.) T.default_head;
  Alcotest.check seconds "body" (Some 60.) T.default_body;
  Alcotest.check seconds "write" (Some 60.) T.default_write;
  Alcotest.check seconds "close" (Some 10.) T.default_close

let test_check_rejects () =
  List.iter
    (fun value ->
       Alcotest.check_raises
         (Printf.sprintf "%h" value)
         (Invalid_argument "M.f: idle_timeout must be positive")
         (fun () -> T.check ~caller:"M.f" "idle_timeout" (Some value)))
    [ 0.; -1.; Float.nan ]

let test_check_accepts () =
  T.check ~caller:"M.f" "idle_timeout" None;
  T.check ~caller:"M.f" "idle_timeout" (Some 0.1)

let test_keep_alive () =
  let hint = Alcotest.(option int) in
  Alcotest.check hint "None" None (T.keep_alive None);
  Alcotest.check hint "0.5" None (T.keep_alive (Some 0.5));
  Alcotest.check hint "1" (Some 1) (T.keep_alive (Some 1.));
  Alcotest.check hint "60.9" (Some 60) (T.keep_alive (Some 60.9))

let test_handshake_limit () =
  Alcotest.check seconds "none" None (T.handshake_limit None None);
  Alcotest.check seconds "idle" (Some 60.) (T.handshake_limit (Some 60.) None);
  Alcotest.check seconds "head" (Some 30.) (T.handshake_limit None (Some 30.));
  Alcotest.check
    seconds
    "both"
    (Some 30.)
    (T.handshake_limit (Some 60.) (Some 30.))

let tests =
  [ "defaults", `Quick, test_defaults
  ; "check rejects a value that is not positive", `Quick, test_check_rejects
  ; "check accepts None and a positive value", `Quick, test_check_accepts
  ; "Keep-Alive hint", `Quick, test_keep_alive
  ; "handshake limit", `Quick, test_handshake_limit
  ]
