let certs = Ache_test_certs.generate ()
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))

let ok = function
  | Ok reply -> reply
  | Error ((_ : Tls.Engine.failure), (_ : string)) ->
    Alcotest.fail "TLS failure"

let rec deliver ~into ~back data =
  match ok (Tls_session.feed into data) with
  | Some reply -> deliver ~into:back ~back:into reply
  | None -> ()

let connect
      ?(config = Ache_test_certs.client_config certs)
      ?(server = Ache_test_certs.server_config certs)
      ()
  =
  let state, hello = Tls.Engine.client (Tls.Config.peer config localhost) in
  let client = Tls_session.create state
  and server = Tls_session.create (Tls.Engine.server server) in
  deliver ~into:server ~back:client hello;
  client, server

let plaintext session =
  let buffer = Ache.Bigstring.create 0x10000 in
  let out = Buffer.create 0x2000 in
  while Tls_session.status session ~close_delimited:false = `Data do
    let n = Tls_session.read session buffer ~off:0 ~len:0x10000 in
    Buffer.add_string out (Ache.Bigstring.substring buffer ~off:0 ~len:n)
  done;
  Buffer.contents out
