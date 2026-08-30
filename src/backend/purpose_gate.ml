(** S-02: the ScriptInfo purpose gate. See the interface for why it is shared. *)

module C = Cabol_cps.Cps_ast
module P = Cabol_common.Plutus_v3

type purpose =
  | Spending
  | Minting
  | Rewarding
  | Certifying
  | Voting
  | Proposing

let v sp name = Cps_builder.var sp name
let i sp n = Cps_builder.int sp n

(* ------------------------------------------------------------------ *)
(* S-02: the Spending ScriptInfo gate.                                  *)
(* ------------------------------------------------------------------ *)

(** Every name bound or referenced anywhere in [t].

    The gate is emitted by {!term}, which has no builder and therefore no
    reservation table, so its wrapper names are chosen against a census of the
    finished term rather than against a fixed list. *)
let term_names (t : C.term) : (string, unit) Hashtbl.t =
  let seen = Hashtbl.create 64 in
  let add name = if not (Hashtbl.mem seen name) then Hashtbl.add seen name () in
  let rec walk = function
    | C.TValue _ | C.TError _ -> ()
    | C.TVar x -> add x
    | C.TLet (x, a, b) -> add x; walk a; walk b
    | C.TLetCont (k, xs, a, b) ->
        add k; List.iter add xs; walk a; walk b
    | C.TApp (f, xs) -> walk f; List.iter walk xs
    | C.TContApp (k, xs) -> add k; List.iter walk xs
    | C.TPrimApp (_, xs, k) -> add k; List.iter walk xs
    | C.TIf (c, a, b) -> walk c; walk a; walk b
    | C.TSelect (t, _) -> walk t
    | C.THalt t -> walk t
  in
  walk t;
  seen

(** [n] distinct short names that appear nowhere in [taken]. Deterministic,
    but never fixed-and-unchecked: a collision moves to the next candidate. *)
let gate_names taken count =
  let rec pick index acc remaining =
    if remaining = 0 then List.rev acc
    else
      let candidate = Printf.sprintf "z%d" index in
      if Hashtbl.mem taken candidate then pick (index + 1) acc remaining
      else begin
        Hashtbl.add taken candidate ();
        pick (index + 1) (candidate :: acc) (remaining - 1)
      end
  in
  pick 0 [] count

(** Exact wrapper names that {!gate_term} will introduce around [body].

    Source-map construction happens before the finalized fragment calls
    [gate_term].  Exposing this deterministic census lets that earlier phase
    attach the purpose site's location to the same collision-free names,
    instead of guessing fixed [zN] binders or emitting an empty map. *)
let gate_names_for_body ~body = gate_names (term_names body) 24

(** The ScriptInfo shape a purpose must present: constructor tag and arity.

    Spending is [Constr 1 [TxOutRef; Maybe Datum]] and Minting is
    [Constr 0 [CurrencySymbol]], so the two differ in both tag and arity and
    neither can satisfy the other's gate. *)
let guard_shape = function
  | Spending -> (P.ScriptInfo.spending_tag, 2)
  | Minting -> (P.ScriptInfo.minting_tag, 1)
  | Rewarding -> (P.ScriptInfo.rewarding_tag, 1)
  | Certifying -> (P.ScriptInfo.certifying_tag, 2)
  | Voting -> (P.ScriptInfo.voting_tag, 1)
  | Proposing -> (P.ScriptInfo.proposing_tag, 2)

(** Convert the kernel purpose carried in [Backend_input.purpose] (set by
    every frontend) to the gate's purpose, so a declared purpose can gate
    its residual without a second translation layer drifting from the first.

    Total: both types name exactly the six V3 script purposes. Unknown /
    unstateable purposes do not exist here — a gate built from this value
    fails closed on any ScriptInfo that does not match the declared shape. *)
let of_kernel_purpose (p : Cabol_kernel.Script_context.purpose) : purpose =
  match p with
  | Cabol_kernel.Script_context.Spending -> Spending
  | Cabol_kernel.Script_context.Minting -> Minting
  | Cabol_kernel.Script_context.Rewarding -> Rewarding
  | Cabol_kernel.Script_context.Certifying -> Certifying
  | Cabol_kernel.Script_context.Voting -> Voting
  | Cabol_kernel.Script_context.Proposing -> Proposing

(** Validate ScriptContext field 2 and then run [body] unchanged.

    Extracts the ScriptInfo, requires the constructor tag and field count of
    [purpose], and only then reaches [body]. The prefix dominates the body, so
    no business logic can run before the purpose is proven. [body] is spliced
    as an untouched subtree — nothing inside it is rewritten. *)
let gate_term ~sp ~context_var ~reject ~purpose ~(body : C.term) =
  let reject_term = Cps_builder.error sp reject in
  match gate_names_for_body ~body with
  | [ c_uc_k; c_pair; c_snd_k; c_fields; c_t1_k; c_t1; c_t2_k; c_t2;
      si_k; si; si_uc_k; si_pair; si_tag_k; si_tag; tag_eq_k; tag_eq;
      si_snd_k; si_fields; si_t1_k; si_t1; si_t2_k; si_t2; two_k; two ] ->
      let expected_tag, expected_fields = guard_shape purpose in
      (* One PTailList per expected field, then the list must be empty: that is
         "exactly [expected_fields] fields". A short ScriptInfo fails closed on
         the tail itself, a long one on the emptiness check. *)
      let si_tails =
        let rec walk current names =
          match names with
          | [] ->
              Cps_builder.letcont sp two_k [ two ]
                (Cps_builder.if_ sp (v sp two) body reject_term)
                (Cps_builder.prim sp C.PNullList [ v sp current ] two_k)
          | (tail_k, tail) :: rest ->
              Cps_builder.letcont sp tail_k [ tail ] (walk tail rest)
                (Cps_builder.prim sp C.PTailList [ v sp current ] tail_k)
        in
        walk si_fields
          (List.filteri
             (fun index _ -> index < expected_fields)
             [ (si_t1_k, si_t1); (si_t2_k, si_t2) ])
      in
      let si_snd =
        Cps_builder.letcont sp si_snd_k [ si_fields ] si_tails
          (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k)
      in
      let tag_check =
        Cps_builder.letcont sp tag_eq_k [ tag_eq ]
          (Cps_builder.if_ sp (v sp tag_eq) si_snd reject_term)
          (Cps_builder.prim sp C.PEq
             [ v sp si_tag; i sp expected_tag ] tag_eq_k)
      in
      let si_tag_body =
        Cps_builder.letcont sp si_tag_k [ si_tag ] tag_check
          (Cps_builder.prim sp C.PFstPair [ v sp si_pair ] si_tag_k)
      in
      let si_uncons =
        Cps_builder.letcont sp si_uc_k [ si_pair ] si_tag_body
          (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k)
      in
      let si_head =
        Cps_builder.letcont sp si_k [ si ] si_uncons
          (Cps_builder.prim sp C.PHeadList [ v sp c_t2 ] si_k)
      in
      let c_tails =
        Cps_builder.letcont sp c_t1_k [ c_t1 ]
          (Cps_builder.letcont sp c_t2_k [ c_t2 ] si_head
             (Cps_builder.prim sp C.PTailList [ v sp c_t1 ] c_t2_k))
          (Cps_builder.prim sp C.PTailList [ v sp c_fields ] c_t1_k)
      in
      let c_snd =
        Cps_builder.letcont sp c_snd_k [ c_fields ] c_tails
          (Cps_builder.prim sp C.PSndPair [ v sp c_pair ] c_snd_k)
      in
      Cps_builder.letcont sp c_uc_k [ c_pair ] c_snd
        (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] c_uc_k)
  (* Unreachable in practice — gate_names returns exactly [count] fresh
     names — but the fallback must fail closed, not run the body ungated:
     an internal bookkeeping bug must not turn into a purpose bypass. *)
  | _ -> reject_term

let gate_program ~reject ~purpose (program : C.program) : C.program =
  match program.params with
  | [] -> program
  | context_var :: _ ->
      let sp = Cps_builder.synthetic_span ~filename:"purpose-gate" () in
      { program with
        body = gate_term ~sp ~context_var ~reject ~purpose ~body:program.body }
