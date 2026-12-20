open Ache
module L = Ache_private.Lifecycle

let seconds = Alcotest.float 0.

let action =
  Alcotest.testable
    (fun ppf (action : L.action) ->
       Format.pp_print_string
         ppf
         (match action with
         | Keep_waiting -> "Keep_waiting"
         | Drop_input -> "Drop_input"
         | Shut_receive -> "Shut_receive"
         | Abort -> "Abort"))
    ( = )

let server () =
  let clocks = L.clocks () in
  let connection =
    Server_connection.create
      ~error_handler:(fun ?request:_ _ respond ->
        Body.Writer.close (respond Headers.empty))
      (fun _ -> L.request_starts clocks)
  in
  let limits =
    L.limits
      { idle = Some 8.
      ; head = None
      ; body = None
      ; write = Some 4.
      ; close = None
      }
  in
  connection, L.server limits clocks connection

let test_write_clock () =
  let _, t = server () in
  Alcotest.(check bool) "stopped at first" true (L.write_clock_stopped t);
  L.start_write_clock t ~now:1.;
  Alcotest.check seconds "while the write waits" 5. (L.write_deadline t);
  L.written t ~now:2. 1000;
  Alcotest.check seconds "not between two writes" Float.infinity (L.next t);
  Alcotest.check
    action
    "the application waits"
    Keep_waiting
    (L.expired t ~now:100.);
  L.start_write_clock t ~now:100.;
  Alcotest.check seconds "goes on after 1 s" 103. (L.write_deadline t);
  L.written t ~now:102. 1047;
  L.start_write_clock t ~now:200.;
  Alcotest.check seconds "2047 bytes: after 3 s" 201. (L.write_deadline t);
  L.written t ~now:200.5 1;
  L.start_write_clock t ~now:300.;
  Alcotest.check seconds "2048 bytes: from zero" 304. (L.write_deadline t);
  L.written t ~now:303. 1;
  L.stop_write_clock t;
  Alcotest.check seconds "stopped" Float.infinity (L.write_deadline t);
  L.start_write_clock t ~now:10.;
  Alcotest.check action "before it" Keep_waiting (L.expired t ~now:13.);
  Alcotest.check action "at it" Abort (L.expired t ~now:14.)

let test_written_at_once () =
  let _, t = server () in
  let waits ~now seconds n =
    L.start_write_clock t ~now;
    L.written t ~now:(now +. seconds) n
  in
  waits ~now:0. 3. 1000;
  L.written_at_once t 1047;
  L.start_write_clock t ~now:10.;
  Alcotest.check seconds "2047 bytes: after 3 s" 11. (L.write_deadline t);
  L.written t ~now:10. 0;
  L.written_at_once t 1;
  L.start_write_clock t ~now:20.;
  Alcotest.check seconds "2048 bytes: from zero" 24. (L.write_deadline t);
  L.written t ~now:21. 0;
  L.stop_write_clock t;
  L.start_write_clock t ~now:30.;
  Alcotest.check seconds "all written: from zero" 34. (L.write_deadline t)

(* A bad request: the connection stops reading, and lingers. *)
let lingering () =
  let connection, t = server () in
  assert (L.read_starts t ~now:0.);
  assert (L.received t ~now:0. 7);
  let input = Bigstring.of_string ~off:0 ~len:7 "BAD\r\n\r\n" in
  ignore (Server_connection.read connection input ~off:0 ~len:7 : int);
  assert (Server_connection.lingers connection);
  t

let test_linger_after_output () =
  let t = lingering () in
  Alcotest.(check bool) "lingers" true (L.read_closes t ~now:(fun () -> 1.));
  Alcotest.check seconds "output left: no limit" Float.infinity (L.next t);
  Alcotest.(check bool) "first" true (L.shut_send t ~now:(fun () -> 2.));
  Alcotest.check seconds "from the end of the output" 10. (L.next t);
  Alcotest.(check bool) "once" false (L.shut_send t ~now:(fun () -> 3.));
  Alcotest.check action "at the limit" Shut_receive (L.expired t ~now:10.);
  Alcotest.(check bool) "receive side" true (L.shut_receive t);
  Alcotest.(check bool) "once" false (L.shut_receive t);
  Alcotest.check seconds "no deadline left" Float.infinity (L.next t)

let test_linger_ends_without_the_timer () =
  let t = lingering () in
  let reads now = L.read_closes t ~now:(fun () -> now) in
  Alcotest.(check bool) "starts" true (reads 1.);
  Alcotest.(check bool) "no limit while output waits" true (reads 1000.);
  Alcotest.(check bool) "send side" true (L.shut_send t ~now:(fun () -> 1000.));
  Alcotest.(check bool) "before its limit" true (reads 1007.);
  Alcotest.(check bool) "at its limit" false (reads 1008.)

let test_no_linger_after_shut () =
  let t = lingering () in
  let no_clock () = Alcotest.fail "a linger read the clock" in
  Alcotest.(check bool) "receive side" true (L.shut_receive t);
  Alcotest.(check bool) "send side" true (L.shut_send t ~now:no_clock);
  Alcotest.(check bool) "no linger" false (L.read_closes t ~now:no_clock);
  Alcotest.check action "nor at a drain" Keep_waiting (L.drain t ~now:1.);
  Alcotest.(check bool) "nor at a read" true (L.read_starts t ~now:1.);
  Alcotest.(check bool) "input is dropped" false (L.received t ~now:1. 1);
  Alcotest.check seconds "no deadline" Float.infinity (L.next t)

let tests =
  [ "write clock", `Quick, test_write_clock
  ; "bytes written without a wait", `Quick, test_written_at_once
  ; ( "a linger counts from the end of the output"
    , `Quick
    , test_linger_after_output )
  ; ( "a linger ends at its limit without the timer"
    , `Quick
    , test_linger_ends_without_the_timer )
  ; "no linger after both sides are shut", `Quick, test_no_linger_after_shut
  ]
