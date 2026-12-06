(** CardaLog parser: an operator-precedence Edinburgh / ISO Prolog reader that
    yields located Horn clauses and directives.

    Admitted body forms: calls, [=], [is], the arithmetic comparisons,
    [\+], [;], [sum_all/3] and [count_all/3]. Everything the paradigm
    guardrail matrix (OPEN-WORLD-GOLDEN-SPEC §3) hard-refuses is rejected
    here with a located, named code:

    - [CLOG-E2811] cut [!]
    - [CLOG-E2812] dynamic database ([assert]/[asserta]/[assertz]/[retract]
      /[retractall]/[abolish])
    - [CLOG-E2813] meta-call and all-solutions ([call], [findall], ...)
    - [CLOG-E2820] legacy uppercase line-DSL keywords ([FACT], [RULE],
      [THRESHOLD])
    - [CLOG-E2821] [while] loops
    - [CLOG-E2822] if-then-else [->] in a clause body

    Syntax errors are [CLOG-E1002]; lexical errors [CLOG-E1001]. *)

(** Parse a whole source into directives and clauses. Reports the first
    error only (a located diagnostic). *)
val parse :
  filename:string ->
  string ->
  (Cardalog_ast.program, Cabol_backend.Diagnostic.t) result

(** Convert a body term (comma-conjunction) to goals; exposed so the checker
    can parse the goal argument of an aggregate. *)
val goals_of_term :
  Cardalog_ast.term -> (Cardalog_ast.goal list, Cabol_backend.Diagnostic.t) result
