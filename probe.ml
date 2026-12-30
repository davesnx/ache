let () =
  let n = 1000 in
  for round = 1 to 30 do
    let t0 = Sys.time ()
    and w0 = Unix.gettimeofday () in
    for i = 1 to n do
      ignore
        (Sys.opaque_identity
           (Tls_crypto.AES.GCM.of_secret
              (String.make 16 (Char.chr ((i + round) land 255)))))
    done;
    let us = (Sys.time () -. t0) *. 1e6 /. float n in
    let wus = (Unix.gettimeofday () -. w0) *. 1e6 /. float n in
    Printf.printf "%.1f cpu %.1f wall\n" us wus
  done
