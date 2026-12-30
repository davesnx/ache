open Ache
let echo reqd =
  let body = Reqd.request_body reqd in
  let req = Reqd.request reqd in
  let acc = Stdlib.Buffer.create 16 in
  let rec go () =
    Body.Reader.schedule_read
      body
      ~on_eof:(fun () ->
        Reqd.respond_with_string
          reqd
          (Response.create `OK)
          (Printf.sprintf "%s %s [%s]" (Method.to_string req.meth) req.target
             (Stdlib.Buffer.contents acc)))
      ~on_error:(fun () ->
        Reqd.respond_with_string reqd (Response.create `OK) "body-error")
      ~on_read:(fun bs ~off ~len ->
        Stdlib.Buffer.add_string acc (Bigstring.substring bs ~off ~len);
        go ())
  in
  go ()
