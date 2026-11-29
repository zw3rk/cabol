(** ADDENDUM 13(6) (user decision 2026-11-23, lane 86 r27): the CABOL R1
    always-accept classifier.

    A script that accepts every transaction (the USAGE R1 form: no
    SCRIPT-PURPOSE, no LINKAGE, no USING, PROCEDURE DIVISION with ACCEPT;
    per the controller ruling under ADDENDUM 15, any purpose-agnostic
    script whose artifact accepts every well-formed transaction) compiles
    unchanged (byte-identical artifact, exit 0) with ONE located warning
    [CBL-W87] on stderr: "this script accepts every transaction (no
    purpose declared)".

    The verdict is computed on the real backend artifact, never on source
    text. First leg (the R1 form): strip the outer lambda spine, check
    that no spine binder occurs free in the body (binders carry
    globally-fresh uniques, so structural equality is reference
    equality), then evaluate the program applied to unit argument(s)
    with the in-tree reference evaluator. Second leg (lane 86 r32, the
    controller ruling under ADDENDUM 15): apply the artifact to one
    representative well-formed V3 [ScriptContext] per transaction class
    (spending with/without datum, minting, rewarding, certifying,
    voting, proposing, plus hostile late/signed/minting members) and
    require unit success on every one — so a
    purpose-agnostic script whose envelope reads the context but whose
    body accepts unconditionally still warns. A program that rejects on
    any context classifies [false], so purposeful scripts (whose
    envelope rejects other purposes) are never warned. *)

module U = Cabol_uplc.Uplc_ast

let code = "CBL-W87"

let message = "this script accepts every transaction (no purpose declared)"

let rec occurs_free (name : U.name) (term : U.term) : bool =
  match term with
  | U.TLocated (_, t) -> occurs_free name t
  | U.Var name' -> name' = name
  | U.Lambda (bound, body) ->
      if bound = name then false else occurs_free name body
  | U.Apply (f, x) -> occurs_free name f || occurs_free name x
  | U.Delay t -> occurs_free name t
  | U.Force t -> occurs_free name t
  | U.Case (scrutinee, branches) ->
      occurs_free name scrutinee || List.exists (occurs_free name) branches
  | U.Constant _ -> false
  | U.Builtin _ -> false
  | U.Error -> false

(** Lane 86 r32 (review r30 B6; controller ruling under ADDENDUM 15):
    one representative well-formed V3 [ScriptContext] per transaction
    class, plus the lane 86 r34 hostile members (review r33 B4: late
    validity, present signer, non-empty mint). The [TxInfo] is the
    review's full 16-field value; the redeemer is unit; each
    [ScriptInfo] carries a minimal payload of the right constructor
    (Minting 0, Spending 1 with inline datum and with no datum,
    Rewarding 2, Certifying 3, Voting 4, Proposing 5).
    The envelope keeps payloads raw by design, so minimal payloads
    decide exactly what the on-chain check decides. *)
let z i = Z.of_int i

let review_txinfo : U.data =
  U.Constr
    ( z 0,
      [
        U.DataList [];
        U.DataList [];
        U.DataList [];
        U.I (z 0);
        U.Map [];
        U.DataList [];
        U.Map [];
        U.Constr
          ( z 0,
            [
              U.Constr (z 0, [ U.Constr (z 1, [ U.I (z 0) ]); U.Constr (z 1, []) ]);
              U.Constr (z 0, [ U.Constr (z 2, []); U.Constr (z 1, []) ]);
            ] );
        U.DataList [];
        U.Map [];
        U.Map [];
        U.Constr (z 0, [ U.B (Bytes.make 1 '\x00') ]);
        U.Map [];
        U.DataList [];
        U.Constr (z 1, []);
        U.I (z 0);
      ] )

let script_context_of_info (info : U.data) : U.constant =
  U.Data (U.Constr (z 0, [ review_txinfo; U.Constr (z 0, []); info ]))

(** Ten representative well-formed V3 contexts: spending with an
    inline datum and with no datum, minting, rewarding, certifying,
    voting, proposing, plus three hostile members (lane 86 r34, review
    r33 B4). The seven tame members all carry an empty signatory list,
    an empty mint, and a validity lower bound of 0, so a deadline
    guard, a signer blacklist, or a no-mint guard never fires on them
    and its script is misreported as accepting every transaction. The
    hostile members close exactly those gaps: a late spending context
    (validity lower bound 2000000, past both the fp01 1000 and the
    op/w2 1000000 deadline thresholds), a signed spending context
    (signatories [0xaa * 28], the review's canonical hostile signer),
    and a minting context carrying one asset under policy 0xbb * 28
    (the review's canonical hostile mint). A script that rejects on
    any context classifies [false], so deadline, blacklist, and
    no-mint guards stay silent while a script that accepts all ten
    still warns. *)
let hostile_signer : bytes = Bytes.make 28 '\xaa'
let hostile_policy : bytes = Bytes.make 28 '\xbb'

let txinfo_with ?(lower = U.Constr (z 1, [ U.I (z 0) ])) ?(mint = U.Map [])
    ?(sigs = []) () : U.data =
  U.Constr
    ( z 0,
      [
        U.DataList [];
        U.DataList [];
        U.DataList [];
        U.I (z 0);
        mint;
        U.DataList [];
        U.Map [];
        U.Constr
          ( z 0,
            [
              U.Constr (z 0, [ lower; U.Constr (z 1, []) ]);
              U.Constr (z 0, [ U.Constr (z 2, []); U.Constr (z 1, []) ]);
            ] );
        U.DataList (List.map (fun s -> U.B s) sigs);
        U.Map [];
        U.Map [];
        U.Constr (z 0, [ U.B (Bytes.make 1 '\x00') ]);
        U.Map [];
        U.DataList [];
        U.Constr (z 1, []);
        U.I (z 0);
      ] )

let representative_contexts : U.constant list =
  let outref = U.Constr (z 0, [ U.B (Bytes.make 1 '\x00'); U.I (z 0) ]) in
  let spend_datum =
    U.Constr (z 1, [ outref; U.Constr (z 0, [ U.Constr (z 0, [ U.I (z 42) ]) ]) ])
  in
  let spend_nodatum = U.Constr (z 1, [ outref; U.Constr (z 1, []) ]) in
  [
    script_context_of_info spend_datum;
    script_context_of_info spend_nodatum;
    script_context_of_info (U.Constr (z 0, [ U.B (Bytes.make 1 '\xaa') ]));
    script_context_of_info
      (U.Constr (z 2, [ U.Constr (z 0, [ U.B (Bytes.make 1 '\xbb') ]) ]));
    script_context_of_info (U.Constr (z 3, []));
    script_context_of_info (U.Constr (z 4, []));
    script_context_of_info (U.Constr (z 5, []));
    (* Hostile: late validity rejects deadline guards. *)
    U.Data
      (U.Constr
         ( z 0,
           [
             txinfo_with ~lower:(U.Constr (z 1, [ U.I (z 2000000) ])) ();
             U.Constr (z 0, []);
             spend_datum;
           ] ));
    (* Hostile: present signer rejects signer blacklists. *)
    U.Data
      (U.Constr
         ( z 0,
           [
             txinfo_with ~sigs:[ hostile_signer ] ();
             U.Constr (z 0, []);
             spend_datum;
           ] ));
    (* Hostile: non-empty mint rejects no-mint guards. *)
    U.Data
      (U.Constr
         ( z 0,
           [
             txinfo_with
               ~mint:
                 (U.Map
                    [
                      ( U.B hostile_policy,
                        U.Map [ (U.B (Bytes.make 1 '\x01'), U.I (z 1)) ] );
                    ])
               ();
             U.Constr (z 0, []);
             U.Constr (z 0, [ U.B hostile_policy ]);
           ] ));
  ]

(** True iff the artifact, applied to one representative context per
    class, returns unit on every one. The envelope pre-applies script
    params, so exactly one argument (the context) remains; a program
    that faults on, or is not a function of, any context classifies
    false (silent). Each probe is a small envelope decode, so the
    ten runs cost milliseconds per compile. *)
let accepts_on_all_contexts (program : U.program) : bool =
  List.for_all
    (fun ctx ->
      match Cabol_backend.Eval_reference.run_applied program [ ctx ] with
      | outcome -> Cabol_backend.Eval_reference.is_unit_success outcome
      | exception _ -> false)
    representative_contexts

let accepts_everything (program : U.program) : bool =
  let rec strip_spine acc term =
    match term with
    | U.TLocated (_, t) -> strip_spine acc t
    | U.Lambda (bound, body) -> strip_spine (bound :: acc) body
    | body -> (List.rev acc, body)
  in
  (match strip_spine [] program.U.term with
  | [], _ -> false
  | spine, body ->
      (not (List.exists (fun name -> occurs_free name body) spine))
      &&
      let args = List.map (fun _ -> U.Unit) spine in
      (match Cabol_backend.Eval_reference.run_applied program args with
      | outcome -> Cabol_backend.Eval_reference.is_unit_success outcome
      | exception _ -> false))
  || accepts_on_all_contexts program

(** Emit the located warning on stderr when [uplc_program] accepts
    everything. Located at the PROCEDURE DIVISION header (cabol style:
    [file:line:col: warning: [CODE] message]); the artifact is untouched
    and the exit status stays 0. *)
let warn_if_always_accept ~file (program : Cabol_common.Ast.program)
    (uplc_program : U.program) : unit =
  if accepts_everything uplc_program then (
    let loc = (program.Cabol_common.Ast.procedure).Cabol_common.Ast.loc in
    Printf.eprintf "%s:%d:%d: warning: [%s] %s\n" file
      loc.Cabol_common.Ast.line_start
      (loc.Cabol_common.Ast.col_start + 1)
      code message)
