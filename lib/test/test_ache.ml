let () =
  Alcotest.run
    "ache unit tests"
    [ "bigstring", Test_bigstring.tests
    ; "version", Test_version.tests
    ; "method", Test_method.tests
    ; "iovec", Test_iovec.tests
    ; "encoder", Test_encoder.tests
    ; "headers", Test_headers.tests
    ; "request", Test_request.tests
    ; "response", Test_response.tests
    ; "status", Test_status.tests
    ; "framing", Test_framing.tests
    ; "grammar", Test_grammar.tests
    ; "oracle", Test_oracle.tests
    ; "parse", Test_parse.tests
    ; "client connection", Test_client_connection.tests
    ; "client", Test_client.tests
    ; "server connection", Test_server_connection.tests
    ; "drain", Test_drain.tests
    ; "server timeouts", Test_server_timeouts.tests
    ; "lifecycle", Test_lifecycle.tests
    ; "clock", Test_clock.tests
    ; "deadlines", Test_deadlines.tests
    ; "request syntax", Test_request_syntax.tests
    ; "websocket", Test_websocket.tests
    ; "testing", Test_testing.tests
    ; "trailers", Test_trailers.tests
    ; "seen fields", Test_seen_fields.tests
    ; "config", Test_config.tests
    ; "allocation", Test_alloc.tests
    ; "forward", Test_forward.tests
    ; "after a rejection", Test_rejection.tests
    ; "connection states", Test_connection_states.tests
    ; ( "bodies"
      , [ "no body expected to complete was cut", `Quick, Helpers.no_body_cut ]
      )
    ]
