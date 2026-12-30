let () = Fuzz_driver.run ~name:"ws" Fuzz_targets.Fuzz_ws.run
