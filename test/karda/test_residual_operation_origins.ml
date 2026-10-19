open OUnit2
open Cabol_karda
open Cabol_backend
open Cabol_cps

module Cps = Cps_ast
module Opt = Cabol_common.Optimization_level
module Types = Cabol_kernel.Types
module Value = Cabol_kernel.Value
module Eval = Eval_reference

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"


let path = "test/karda/residual-operation-origins.karda"
let get = function Ok x -> x | Error _ -> assert_failure "fixture construction failed"
let loc (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = path; line_start = span.start_pos.line; line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1; col_end = span.end_pos.column - 1 }
let rhs checked role =
  List.find_map (function
    | Typed.Checked_binding b when b.source_binding.Syntax.node.Syntax.name.Syntax.node = role ->
        Some (loc b.value.Typed.source.Syntax.span)
    | _ -> None) checked |> Option.get
let children = function
  | Cps.TLocated (_, t) | Cps.TSelect (t, _) | Cps.THalt t -> [t]
  | Cps.TLet (_, a, b) | Cps.TLetCont (_, _, a, b) -> [a;b]
  | Cps.TApp (f, args) -> f :: args
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) -> args
  | Cps.TIf (c, a, b) -> [c;a;b]
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> []
let rec nodes origin term =
  match term with
  | Cps.TLocated (l, t) -> nodes (Some l) t
  | t -> (origin,t) :: List.concat_map (nodes origin) (children t)
let starts prefix s = String.starts_with ~prefix s
let printer = function
  | None -> "unlocated"
  | Some (l : Cabol_common.Ast.loc) -> Printf.sprintf "%d:%d-%d:%d"
      l.line_start l.col_start l.line_end l.col_end
let assert_origin label expected wrong actual =
  assert_bool (label ^ " must reject the sibling/selected origin") (actual <> Some wrong);
  assert_equal ~msg:label ~printer (Some expected) actual
let phase body ~prefix ~op ~expected ~wrong ~minimum =
  let uses = List.filter_map (function
    | origin, Cps.TPrimApp (p, args, k) when p = op && starts prefix k -> Some (origin,args)
    | _ -> None) (nodes None body) in
  assert_bool (prefix ^ " repeated walk is nonvacuous") (List.length uses >= minimum);
  List.iter (fun (origin,args) ->
    assert_origin (prefix ^ " primitive") expected wrong origin;
    List.iter (fun arg -> List.iter (fun (origin,_) ->
      assert_origin (prefix ^ " operand") expected wrong origin) (nodes None arg)) args) uses
let terminal body expected wrong =
  let uses = List.filter (function _, (Cps.THalt _ | Cps.TError _) -> true | _ -> false)
    (nodes None body) in
  assert_bool "terminal checks are nonvacuous" (uses <> []);
  List.iter (fun (origin,_) -> assert_origin "terminal" expected wrong origin) uses
let beneficiary = Types.Pub_key_hash.of_string "beneficiary"
let custodian = Types.Pub_key_hash.of_string "custodian"
let address hash = Cabol_kernel.Credential.make
  ~payment:(Cabol_kernel.Credential.payment_pubkey hash) ()
let value n = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int n))
let fc01 () =
  let checked = get (Fc01_residual.lower_source ~guard_id:"origin"
    ~source_guard:"outputs" ~maximum:(Z.of_int 8) fc01_source) in
  let fixture = Fc01_residual.{outputs =
    [{address=address beneficiary;value=value 3}; {address=address custodian;value=value 7}];
    datum_amount=Z.of_int 3; datum_deadline=Z.of_int 10; validity_from=Z.of_int 10} in
  let art = get (Fc01_residual.compile ~path ~checked ~target:beneficiary fixture) in
  Fc01_residual.checked_program checked, Fc01_residual.input art
let fc05 () =
  let checked = get (Fc05_residual.lower_source ~output_guard_id:"outputs"
    ~signer_guard_id:"signers" ~output_source:"outputs" ~signer_source:"signers"
    ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8) fc05_source) in
  let fixture = Fc05_residual.{outputs =
    [{address=address beneficiary;value=value 3}; {address=address custodian;value=value 7}];
    signers=[beneficiary;custodian]; beneficiary;custodian;amount=Z.of_int 3;
    deadline=Z.of_int 10;validity_from=Z.of_int 10;action="CLAIM"} in
  let art = get (Fc05_residual.compile ~path ~checked fixture) in
  Fc05.checked checked, Fc05_residual.input art
let mask () =
  let source = String.concat "\n" (List.filteri (fun i _ -> i < 4)
    (String.split_on_char '\n' fc01_source)) in
  let checked = get (Output_mask_residual.lower_source ~guard_id:"outputs"
    ~source_guard:"outputs" ~maximum:(Z.of_int 8) source) in
  let fixture = Output_mask_residual.[{address=address beneficiary;value=value 3};
    {address=address custodian;value=value 7}] in
  let art = get (Output_mask_residual.compile ~path ~checked ~target:beneficiary
    ~threshold:(Z.of_int 3) fixture ~reject_message:"payment") in
  Output_mask_residual.checked_program checked, art.input
let check_outputs make filter sum _ =
  let checked,input = make () in
  let body = input.Backend_input.program.body in
  phase body ~prefix:filter ~op:Cps.PEq ~expected:(rhs checked "matches")
    ~wrong:(rhs checked "selected") ~minimum:3;
  phase body ~prefix:sum ~op:Cps.PAdd ~expected:(rhs checked "paid")
    ~wrong:(rhs checked "selected") ~minimum:3
let check_signers _ =
  let checked,input = fc05 () in
  List.iter (fun (role,other,prefix) ->
    phase input.program.body ~prefix ~op:Cps.PEq ~expected:(rhs checked role)
      ~wrong:(rhs checked other) ~minimum:5)
    ["beneficiary_signed","custodian_signed","k_fc05_sig_b";
     "custodian_signed","beneficiary_signed","k_fc05_sig_c"]
let check_terminal make role _ =
  let checked,input = make () in
  let expected = if role = "_terminal" then
    List.find_map (function Typed.Checked_require r -> Some (loc r.source_require.Syntax.span)
      | _ -> None) checked |> Option.get
    else rhs checked role in
  terminal input.Backend_input.program.body expected (rhs checked "selected")
let levels = [Opt.O0;Opt.O1;Opt.O2;Opt.O3]
let compile level input =
  let config = Backend_config.default () in
  let outcome = Compile.compile_from_cps {config with optimization=level;
    emit_source_map=true; residual_mode=Some Backend_artifacts.Fixture_residual} input in
  match outcome.artifacts with Some a -> a | None -> assert_failure "compile failed"
let rec strip_uplc =
  let open Cabol_uplc.Uplc_ast in function
  | TLocated (_, t) -> strip_uplc t
  | Lambda (n,t) -> Lambda (n,strip_uplc t)
  | Apply (a,b) -> Apply (strip_uplc a,strip_uplc b)
  | Delay t -> Delay (strip_uplc t)
  | Force t -> Force (strip_uplc t)
  | Case (c, bs) -> Case (strip_uplc c, List.map strip_uplc bs)
  | (Var _ | Constant _ | Builtin _ | Error) as t -> t
let identity make _ =
  let _,input = make () in
  List.iter (fun level ->
    let a = compile level input in
    let b = compile level {input with program={input.program with
      body=Cps.strip_locations input.program.body}} in
    assert_equal ~msg:"located/stripped pretty identity" a.uplc_text b.uplc_text;
    assert_equal ~msg:"located/stripped compact identity" a.uplc_compact_text b.uplc_compact_text;
    assert_equal ~msg:"located/stripped UPLC AST identity"
      (strip_uplc a.uplc_program.term)
      (strip_uplc b.uplc_program.term)) levels
let rec uplc_nodes origin term =
  let open Cabol_uplc.Uplc_ast in
  match term with
  | TLocated (l,t) -> uplc_nodes (Some l) t
  | t -> (origin,t) :: List.concat_map (uplc_nodes origin) (match t with
    | Lambda (_,t) | Delay t | Force t -> [t]
    | Apply (a,b) -> [a;b]
    | Case (c, bs) -> c :: bs
    | Var _ | Constant _ | Builtin _ | Error -> []
    | TLocated _ -> assert false)
let surviving make signer_roles _ =
  let checked,input = make () in
  let early = { (rhs checked "selected") with Cabol_common.Ast.line_start=99;line_end=99 } in
  let body = Cps.TLet ("unused_early",Cps.TLocated (early,Cps.TVar "ctx"),input.Backend_input.program.body) in
  List.iter (fun level ->
    let arts = compile level {input with program={input.program with body}} in
    let nodes = uplc_nodes None arts.uplc_program.term in
    (* UPLC intentionally locates variable leaves, not builtin nodes. Read
       the surviving operands of the actual primitive application. *)
    let origins builtin = List.concat_map (function
      | _,Cabol_uplc.Uplc_ast.Apply
          (Cabol_uplc.Uplc_ast.Apply (Cabol_uplc.Uplc_ast.Builtin b,a),c)
        when b = builtin ->
          List.filter_map (function
            | origin,Cabol_uplc.Uplc_ast.Var _ -> Some origin
            | _ -> None) (uplc_nodes None a @ uplc_nodes None c)
      | _ -> []) nodes in
    let eqs = origins Cabol_uplc.Uplc_ast.EqualsInteger in
    let adds = origins Cabol_uplc.Uplc_ast.AddInteger in
    let filter = rhs checked "matches" and sum = rhs checked "paid" in
    assert_bool ("surviving filter at " ^ Opt.to_string level ^ ": expected " ^ printer (Some filter) ^ "; actual " ^ String.concat "," (List.map printer eqs)) (List.mem (Some filter) eqs);
    assert_bool "surviving sum is nonvacuous" (adds <> []);
    List.iter (assert_origin "surviving sum" sum (rhs checked "selected")) adds;
    assert_bool "filter does not inherit selection" (not (List.mem (Some (rhs checked "selected")) eqs));
    List.iter (fun role -> assert_bool ("surviving " ^ role)
      (List.mem (Some (rhs checked role)) eqs)) signer_roles;
    let early_uses = List.filter (function
      | Some l,Cabol_uplc.Uplc_ast.Var (Cabol_uplc.Uplc_ast.Name ("ctx",_)) -> l = early
      | _ -> false) nodes in
    assert_equal ~msg:"unused early origin is removed while phase origins survive"
      (if level=Opt.O0 then 1 else 0) (List.length early_uses)) levels
let () = run_test_tt_main ("residual-operation-origins" >::: [
  "FC01 repeated outputs" >:: check_outputs fc01 "k_fc01_keep" "k_fc01_add";
  "FC05 repeated outputs" >:: check_outputs fc05 "k_fc05_out_keep" "k_fc05_out_added";
  "output mask repeated outputs" >:: check_outputs mask "k_keep" "k_added";
  "FC05 repeated signer siblings" >:: check_signers;
  "FC01 terminal" >:: check_terminal fc01 "_terminal";
  "FC05 terminal" >:: check_terminal fc05 "_terminal";
  "mask terminal" >:: check_terminal mask "paid";
  "FC01 O0-O3 removed and surviving origins" >:: surviving fc01 [];
  "FC05 O0-O3 removed and surviving siblings" >:: surviving fc05 ["beneficiary_signed";"custodian_signed"];
  "mask O0-O3 removed and surviving origins" >:: surviving mask [];
  "FC01 O0-O3 identity" >:: identity fc01;
  "FC05 O0-O3 identity" >:: identity fc05;
  "mask O0-O3 identity" >:: identity mask])
