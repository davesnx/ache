(lang dune 3.17)

(name ache)

(generate_opam_files true)

(source
 (github davesnx/ache))

(license BSD-3-Clause)

(authors
 "David Sancho <dsnxmoreno@gmail.com>"
 "Spiros Eliopoulos"
 "Antonio Nuno Monteiro")

(maintainers "David Sancho <dsnxmoreno@gmail.com>")

(package
 (name ache)
 (synopsis "High-performance, memory-efficient HTTP/1.1 for OCaml")
 (description
  "ache is an HTTP/1.1 client and server library. It parses and serializes messages and keeps the state of a connection, without doing I/O itself; the ache-eio, ache-lwt and ache-miou packages run it on sockets. ache is a fork of httpun and httpaf: it rejects requests that RFC 9110 and RFC 9112 do not allow, sets the framing of each response, limits head size, and parses heads with a hand-written parser.")
 (documentation "https://ocaml.org/p/ache/latest/doc/index.html")
 (tags
  (http http-server http-client web))
 (depends
  (ocaml
   (>= 5.3))
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))
  (qcheck-core
   (and
    (>= 0.25)
    :with-test))
  (ocamlformat
   (and
    (= 0.29.0)
    :with-dev-setup))))

(package
 (name ache-eio)
 (synopsis "Eio runtime for ache")
 (description
  "Runs ache HTTP/1.1 servers and clients on any Eio two-way flow, such as a TCP socket or a TLS flow.")
 (documentation "https://ocaml.org/p/ache-eio/latest/doc/index.html")
 (tags
  (http http-server http-client web eio))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (cstruct
   (>= 6.0.1))
  (eio
   (and
    (>= 1.4)
    (< 2.0)))
  (eio_main :with-test)
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))

(package
 (name ache-tls)
 (authors
  "David Sancho <dsnxmoreno@gmail.com>"
  "David Kaloper Meršinjak"
  "Hannes Mehnert")
 (synopsis "TLS for ache: ocaml-tls and the symmetric ciphers of mirage-crypto")
 (description
  "The TLS protocol engine of ocaml-tls (module Tls) and the symmetric ciphers of mirage-crypto (module Tls_crypto), kept as ache code, with the TLS session that the ache-eio-tls, ache-lwt-tls and ache-miou-tls packages share. A program that links ache-tls cannot also link the tls package of opam: both define the module Tls.")
 (license "BSD-3-Clause AND BSD-2-Clause AND ISC AND MIT")
 (documentation "https://ocaml.org/p/ache-tls/latest/doc/index.html")
 (tags
  (http tls crypto))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (dune-configurator
   (>= 2.9.3))
  (eqaf
   (>= 0.9))
  (x509
   (>= 1.2.0))
  (mirage-crypto-rng
   (>= 2.4.1))
  (mirage-crypto-pk
   (>= 2.4.1))
  (mirage-crypto-ec
   (>= 2.4.1))
  (mirage-crypto
   (and
    (>= 2.4.1)
    :with-test))
  (asn1-combinators
   (and
    (>= 0.3.1)
    :with-test))
  (kdf
   (>= 1.0.0))
  (digestif
   (>= 1.3.0))
  (domain-name
   (>= 0.3.0))
  (fmt
   (>= 0.9.0))
  logs
  ipaddr
  (ohex
   (>= 0.2.0))
  (ptime
   (>= 1.2.0))
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))
  (cmdliner
   (and
    (>= 1.3.0)
    :with-test))))

(package
 (name ache-eio-tls)
 (authors
  "David Sancho <dsnxmoreno@gmail.com>"
  "Spiros Eliopoulos"
  "Antonio Nuno Monteiro"
  "Thomas Leonard"
  "Hannes Mehnert")
 (synopsis "TLS for the Eio runtime of ache")
 (description
  "Runs ache HTTP/1.1 servers and clients over TLS on Eio flows, with the ocaml-tls of ache-tls (module Tls_eio, installed as ache-eio-tls.tls-eio). A client reports a response that ends at the close of the connection without a TLS close_notify as an error.")
 (license "BSD-3-Clause AND BSD-2-Clause")
 (documentation "https://ocaml.org/p/ache-eio-tls/latest/doc/index.html")
 (tags
  (http http-server http-client web eio tls))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (ache-eio
   (= :version))
  (ache-tls
   (= :version))
  domain-name
  (cstruct
   (>= 6.0.1))
  (eio
   (and
    (>= 1.4)
    (< 2.0)))
  ipaddr
  (x509
   (>= 1.2.0))
  (ptime
   (>= 1.2.0))
  (eio_main :with-test)
  (eio_posix :with-test)
  (mirage-crypto-rng :with-test)
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))

(package
 (name ache-lwt)
 (synopsis "Lwt runtime for ache")
 (description
  "Runs ache HTTP/1.1 servers and clients on Lwt_unix sockets. The Make functor accepts any other socket type, such as a TLS socket. The application must ignore SIGPIPE.")
 (documentation "https://ocaml.org/p/ache-lwt/latest/doc/index.html")
 (tags
  (http http-server http-client web lwt))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (lwt
   (>= 5.7.0))
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))

(package
 (name ache-miou)
 (synopsis "Miou runtime for ache")
 (description
  "Runs ache HTTP/1.1 servers and clients on Miou_unix sockets. The Make functor accepts any other socket type, such as a TLS socket. The application must ignore SIGPIPE.")
 (documentation "https://ocaml.org/p/ache-miou/latest/doc/index.html")
 (tags
  (http http-server http-client web miou))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (miou
   (and
    (>= 0.10.0)
    (< 0.11.0)))
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))

(package
 (name ache-lwt-tls)
 (authors
  "David Sancho <dsnxmoreno@gmail.com>"
  "Spiros Eliopoulos"
  "Antonio Nuno Monteiro"
  "Hannes Mehnert"
  "David Kaloper Meršinjak")
 (synopsis "TLS for the Lwt runtime of ache")
 (description
  "Runs ache HTTP/1.1 servers and clients over TLS on Lwt_unix sockets, with the ocaml-tls of ache-tls (module Tls_lwt, installed as ache-lwt-tls.tls-lwt). A client reports a response that ends at the close of the connection without a TLS close_notify as an error.")
 (license "BSD-3-Clause AND BSD-2-Clause")
 (documentation "https://ocaml.org/p/ache-lwt-tls/latest/doc/index.html")
 (tags
  (http http-server http-client web lwt tls))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (ache-lwt
   (= :version))
  (ache-tls
   (= :version))
  domain-name
  ipaddr
  (lwt
   (>= 5.7.0))
  (x509
   (>= 1.2.0))
  (ptime
   (>= 1.2.0))
  (mirage-crypto-rng
   (>= 2.4.1))
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))

(package
 (name ache-miou-tls)
 (authors
  "David Sancho <dsnxmoreno@gmail.com>"
  "Spiros Eliopoulos"
  "Antonio Nuno Monteiro"
  "Romain Calascibetta"
  "Hannes Mehnert")
 (synopsis "TLS for the Miou runtime of ache")
 (description
  "Runs ache HTTP/1.1 servers and clients over TLS on Miou_unix sockets, with the ocaml-tls of ache-tls (module Tls_miou_unix, installed as ache-miou-tls.tls-miou-unix). A client reports a response that ends at the close of the connection without a TLS close_notify as an error. The application must ignore SIGPIPE.")
 (license "BSD-3-Clause AND BSD-2-Clause")
 (documentation "https://ocaml.org/p/ache-miou-tls/latest/doc/index.html")
 (tags
  (http http-server http-client web miou tls))
 (depends
  (ocaml
   (>= 5.3))
  (ache
   (= :version))
  (ache-miou
   (= :version))
  (ache-tls
   (= :version))
  domain-name
  ipaddr
  (miou
   (and
    (>= 0.10.0)
    (< 0.11.0)))
  (x509
   (>= 1.2.0))
  (ptime :with-test)
  (mirage-crypto-rng :with-test)
  (alcotest
   (and
    (>= 1.7.0)
    :with-test))))
