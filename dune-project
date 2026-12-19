(lang dune 3.0)

(using menhir 2.1)

(name cabol)

(generate_opam_files true)

(source
 (github zw3rk/cabol))

(authors "CABOL Team")

(maintainers "CABOL Team")

(license Apache-2.0)

(documentation https://github.com/zw3rk/cabol)

(package
 (name cabol)
 (synopsis "CABOL - Cardano Business Oriented Language Compiler")
 (description "CABOL language-family compilers, including the CardaQL SQL-92 frontend, targeting Cardano UPLC")
 (depends
  ocaml
  dune
  menhir
  digestif
  bls12-381
  hacl-star
  zarith
  ppx_deriving
  ppx_sexp_conv
  ppx_yojson_conv
  yojson
  sexplib)
 (tags
  (blockchain cardano compiler dsl)))
