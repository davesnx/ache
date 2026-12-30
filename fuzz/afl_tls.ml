let () =
  Fuzz_targets.Fuzz_tls.warmup ();
  Fuzz_driver.run ~name:"tls" Fuzz_targets.Fuzz_tls.run
