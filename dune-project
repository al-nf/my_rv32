(lang dune 3.22)

(name my_rv32)

(generate_opam_files true)

(source
 (github al-nf/my_rv32))

(authors "Alan Fung <alankjfung@gmail.com>")

(maintainers "Alan Fung <alankjfung@gmail.com>")

(package
 (name my_rv32)
 (synopsis "A pipelined RV32 processor built with Hardcaml")
 (description "An educational five-stage RV32 processor with forwarding and hazard detection.")
 (depends (ocaml (>= 4.13)) base hardcaml ppx_jane ppx_hardcaml)
 (tags (riscv hardcaml hardware)))

; See the complete stanza docs at https://dune.readthedocs.io/en/stable/reference/dune-project/index.html
