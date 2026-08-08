(** A4g-S1 — additive composable ScriptContext CPS fragments. *)

open Cabol_cps

module A = Cabol_common.Ast
module C = Cps_ast

(* M=8 already produces a multi-megabyte teaching artifact.  Keep the public
   bound honest until W11-C measures and improves the backend cost envelope. *)
let max_outputs_ceiling = 8

type site = {
  stable_name : string;
  loc : A.loc;
}

type scope = { stable_name : string }

type error = {
  code : string;
  message : string;
}

type evidence = {
  name : string;
  loc : A.loc;
  use_site : bool;
}

type fragment = {
  scope : scope;
  body : C.term;
  evidence : evidence list;
  generated_names : string list;
}

let ( let* ) = Result.bind

let error_code e = e.code
let error_message e = e.message

let error ~code message = Error { code; message }

let make_scope stable_name =
  if String.trim stable_name = "" then
    error ~code:"A4G-E-SCOPE" "A4g scope must not be empty"
  else Ok { stable_name }

let scope = make_scope

let valid_loc (loc : A.loc) =
  String.trim loc.filename <> ""
  && loc.line_start >= 1
  && loc.line_end >= loc.line_start
  && loc.col_start >= 0
  && loc.col_end >= loc.col_start

let validate_scope scope =
  if String.trim scope.stable_name = "" then
    error ~code:"A4G-E-SCOPE" "A4g scope must not be empty"
  else Ok ()

let validate_site (site : site) =
  if String.trim site.stable_name = "" then
    error ~code:"A4G-E-SITE" "A4g site stable_name must not be empty"
  else if not (valid_loc site.loc) then
    error ~code:"A4G-E-SITE"
      (Printf.sprintf "A4g site %S has an invalid source location"
         site.stable_name)
  else Ok ()

let validate_context context_var =
  if String.trim context_var = "" then
    error ~code:"A4G-E-CONTEXT" "A4g context variable must not be empty"
  else
    let has_whitespace = ref false in
    String.iter
      (fun c -> if Char.code c <= 32 then has_whitespace := true)
      context_var;
    if !has_whitespace then
      error ~code:"A4G-E-CONTEXT"
        "A4g context variable must not contain whitespace"
    else Ok ()

let validate_message label message =
  if message = "" then
    error ~code:"A4G-E-MESSAGE"
      (Printf.sprintf "A4g %s message must not be empty" label)
  else Ok ()

(* Backend_input.No_fields is an invariant of these fragments, not merely a
   property of the current constructors.  Validate the complete supplied
   continuation before composing it so a future fragment implementation
   cannot smuggle a field selection into the shared builder. *)
let rec validate_no_fields_term (term : C.term) =
  let rec validate_terms terms =
    match terms with
    | [] -> Ok ()
    | term :: rest ->
        let* () = validate_no_fields_term term in
        validate_terms rest
  in
  match term with
  | C.TValue _ | C.TVar _ | C.TError _ -> Ok ()
  | C.TSelect (_, field) ->
      error ~code:"A4G-E-FIELD-SELECT"
        (Printf.sprintf
           "A4g fragment contains field selection TSelect .%s under No_fields"
           field)
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      let* () = validate_no_fields_term value in
      validate_no_fields_term body
  | C.TApp (fn, args) ->
      let* () = validate_no_fields_term fn in
      validate_terms args
  | C.TContApp (_, args) -> validate_terms args
  | C.TPrimApp (_, args, _) -> validate_terms args
  | C.TIf (condition, when_true, when_false) ->
      let* () = validate_no_fields_term condition in
      let* () = validate_no_fields_term when_true in
      validate_no_fields_term when_false
  | C.THalt body -> validate_no_fields_term body

let span (site : site) : Cps_builder.span =
  {
    filename = site.loc.filename;
    line_start = site.loc.line_start;
    line_end = site.loc.line_end;
    col_start = site.loc.col_start;
    col_end = site.loc.col_end;
  }

(* Encode every input byte as a fixed-width token that survives the UPLC
   printer's name sanitisation.  Encoding every byte, including letters and
   digits, avoids collisions such as ["x2d"] versus ["-"]. *)
let encode_name text =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c ->
      let n = Char.code c in
      Buffer.add_string b (Printf.sprintf "x%02x" n))
    text;
  Buffer.contents b

type builder = {
  scope : scope;
  context_var : string;
  downstream : fragment;
  used : (string, unit) Hashtbl.t;
  reserved : (string, unit) Hashtbl.t;
  mutable local_evidence : evidence list;
  mutable local_generated : string list;
}

let duplicate_name name =
  error ~code:"A4G-E-DUPLICATE-NAME"
    (Printf.sprintf "A4g generated/source-map name %S occurs more than once"
       name)

let scope_mismatch expected actual =
  error ~code:"A4G-E-SCOPE-MISMATCH"
    (Printf.sprintf "A4g fragment scope %S does not match requested scope %S"
       actual.stable_name expected.stable_name)

let add_evidence b ~name ~loc ~use_site =
  if Hashtbl.mem b.used name then duplicate_name name
  else (
    Hashtbl.add b.used name ();
    b.local_evidence <- b.local_evidence @ [ { name; loc; use_site } ];
    Ok ())

let fresh b ~(role : string) ~(index : int) (site : site) =
  let name =
    Printf.sprintf "a4g_%s_%s_%s_%d" (encode_name b.scope.stable_name)
      (encode_name site.stable_name) (encode_name role) index
  in
  if Hashtbl.mem b.reserved name then duplicate_name name
  else
    let* () = add_evidence b ~name ~loc:site.loc ~use_site:true in
    b.local_generated <- b.local_generated @ [ name ];
    Ok name

let add_site b (site : site) =
  add_evidence b ~name:site.stable_name ~loc:site.loc ~use_site:false

let builder ~(scope : scope) ~(context_var : string) ~(success : fragment)
    (sites : site list) =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_no_fields_term success.body in
  if success.scope.stable_name <> scope.stable_name then
    scope_mismatch scope success.scope
  else
    let rec validate_sites = function
      | [] -> Ok ()
      | site :: rest ->
          let* () = validate_site site in
          validate_sites rest
    in
    let* () = validate_sites sites in
    let used = Hashtbl.create 128 in
    let reserved = Hashtbl.create 2 in
    Hashtbl.add reserved context_var ();
    let b =
      {
        scope;
        context_var;
        downstream = success;
        used;
        reserved;
        local_evidence = [];
        local_generated = [];
      }
    in
    List.iter (fun e -> Hashtbl.replace b.used e.name ()) success.evidence;
    let rec add_sites = function
      | [] -> Ok b
      | site :: rest ->
          let* () = add_site b site in
          add_sites rest
    in
    add_sites sites

let finish b body =
  {
    scope = b.scope;
    body;
    evidence = b.local_evidence @ b.downstream.evidence;
    generated_names = b.local_generated @ b.downstream.generated_names;
  }

let v sp name = Cps_builder.var sp name
let i sp n = Cps_builder.int sp n
let bytes sp value = Cps_builder.value sp (C.VByteString (Bytes.copy value))

type context_names = {
  sc_uc_k : string;
  sc_pair : string;
  sc_snd_k : string;
  sc_fields : string;
  txinfo_k : string;
  txinfo : string;
  ti_uc_k : string;
  ti_pair : string;
  ti_snd_k : string;
  ti_fields : string;
}

let context_names b site =
  let* sc_uc_k = fresh b ~role:"context_unconstr_k" ~index:0 site in
  let* sc_pair = fresh b ~role:"context_pair" ~index:0 site in
  let* sc_snd_k = fresh b ~role:"context_snd_k" ~index:0 site in
  let* sc_fields = fresh b ~role:"context_fields" ~index:0 site in
  let* txinfo_k = fresh b ~role:"txinfo_head_k" ~index:0 site in
  let* txinfo = fresh b ~role:"txinfo" ~index:0 site in
  let* ti_uc_k = fresh b ~role:"txinfo_unconstr_k" ~index:0 site in
  let* ti_pair = fresh b ~role:"txinfo_pair" ~index:0 site in
  let* ti_snd_k = fresh b ~role:"txinfo_snd_k" ~index:0 site in
  let* ti_fields = fresh b ~role:"txinfo_fields" ~index:0 site in
  Ok
    {
      sc_uc_k;
      sc_pair;
      sc_snd_k;
      sc_fields;
      txinfo_k;
      txinfo;
      ti_uc_k;
      ti_pair;
      ti_snd_k;
      ti_fields;
    }

let wrap_context b site n ~(body : C.term) =
  let sp = span site in
  Cps_builder.letcont sp n.sc_uc_k [ n.sc_pair ]
    (Cps_builder.letcont sp n.sc_snd_k [ n.sc_fields ]
       (Cps_builder.letcont sp n.txinfo_k [ n.txinfo ]
          (Cps_builder.letcont sp n.ti_uc_k [ n.ti_pair ]
             (Cps_builder.letcont sp n.ti_snd_k [ n.ti_fields ] body
                (Cps_builder.prim sp C.PSndPair [ v sp n.ti_pair ] n.ti_snd_k))
             (Cps_builder.prim sp C.PUnConstrData [ v sp n.txinfo ] n.ti_uc_k))
          (Cps_builder.prim sp C.PHeadList [ v sp n.sc_fields ] n.txinfo_k))
       (Cps_builder.prim sp C.PSndPair [ v sp n.sc_pair ] n.sc_snd_k))
    (Cps_builder.prim sp C.PUnConstrData [ v sp b.context_var ] n.sc_uc_k)

(* Emit exactly [n] PTailList operations and then apply [k]. *)
let rec tails b site ~(from_var : string) ~(n : int) ~(k : string) =
  if n <= 0 then Ok (Cps_builder.cont_app (span site) k [ v (span site) from_var ])
  else
    let* next_k = fresh b ~role:"context_tail_k" ~index:n site in
    let* next = fresh b ~role:"context_tail" ~index:n site in
    let* body = tails b site ~from_var:next ~n:(n - 1) ~k in
    Ok
      (Cps_builder.letcont (span site) next_k [ next ] body
         (Cps_builder.prim (span site) C.PTailList [ v (span site) from_var ] next_k))

let unit_success ~scope ~site =
  let* () = validate_scope scope in
  let* () = validate_site site in
  let sp = span site in
  Ok
    { scope;
      body = Cps_builder.halt sp (Cps_builder.unit sp);
      evidence = [ { name = site.stable_name; loc = site.loc; use_site = false } ];
      generated_names = [] }

let signer_present ~scope ~context_var ~pkh ~site ~reject ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* null_k = fresh b ~role:"signer_null_k" ~index:0 site in
  let* is_nil = fresh b ~role:"signer_is_nil" ~index:0 site in
  let* head_k = fresh b ~role:"signer_head_k" ~index:0 site in
  let* head = fresh b ~role:"signer_head" ~index:0 site in
  let* bytes_k = fresh b ~role:"signer_unb_k" ~index:0 site in
  let* head_bytes = fresh b ~role:"signer_bytes" ~index:0 site in
  let* eq_k = fresh b ~role:"signer_equals_k" ~index:0 site in
  let* equal = fresh b ~role:"signer_equal" ~index:0 site in
  let* tail_k = fresh b ~role:"signer_tail_k" ~index:0 site in
  let* tail = fresh b ~role:"signer_tail" ~index:0 site in
  let* self = fresh b ~role:"signer_self" ~index:0 site in
  let* xs = fresh b ~role:"signer_xs" ~index:0 site in
  let* loop = fresh b ~role:"signer_loop" ~index:0 site in
  let walk =
    Cps_builder.letcont sp null_k [ is_nil ]
      (Cps_builder.if_ sp (v sp is_nil)
         (Cps_builder.error sp reject)
         (Cps_builder.letcont sp head_k [ head ]
            (Cps_builder.letcont sp bytes_k [ head_bytes ]
               (Cps_builder.letcont sp eq_k [ equal ]
                  (Cps_builder.if_ sp (v sp equal) success.body
                     (Cps_builder.letcont sp tail_k [ tail ]
                        (C.TApp (C.TVar self, [ v sp tail ]))
                        (Cps_builder.prim sp C.PTailList [ v sp xs ] tail_k)))
                  (Cps_builder.prim sp C.PEqualsByteString
                     [ bytes sp pkh; v sp head_bytes ] eq_k))
               (Cps_builder.prim sp C.PUnBData [ v sp head ] bytes_k))
            (Cps_builder.prim sp C.PHeadList [ v sp xs ] head_k)))
      (Cps_builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  let fix_term =
    C.TApp
      (C.TValue (C.VBuiltin "fix"),
       [ C.TApp
           (C.TValue (C.VBuiltin "lambda"),
            [ C.TVar self;
              C.TApp
                (C.TValue (C.VBuiltin "lambda"), [ C.TVar xs; walk ]) ]) ])
  in
  let* at8_k = fresh b ~role:"signer_at8_k" ~index:0 site in
  let* at8 = fresh b ~role:"signer_at8" ~index:0 site in
  let* sig_data_k = fresh b ~role:"signer_data_k" ~index:0 site in
  let* sig_data = fresh b ~role:"signer_data" ~index:0 site in
  let* sig_list_k = fresh b ~role:"signer_list_k" ~index:0 site in
  let* sig_list = fresh b ~role:"signer_list" ~index:0 site in
  let* cn = context_names b site in
  let* after_field = tails b site ~from_var:cn.ti_fields ~n:8 ~k:at8_k in
  let core =
    Cps_builder.letcont sp at8_k [ at8 ]
      (Cps_builder.letcont sp sig_data_k [ sig_data ]
         (Cps_builder.letcont sp sig_list_k [ sig_list ]
            (C.TLet (loop, fix_term, C.TApp (C.TVar loop, [ v sp sig_list ])))
            (Cps_builder.prim sp C.PUnListData [ v sp sig_data ] sig_list_k))
         (Cps_builder.prim sp C.PHeadList [ v sp at8 ] sig_data_k))
      after_field
  in
  Ok (finish b (wrap_context b site cn ~body:core))

let validity_starts_at_or_after ~scope ~context_var ~deadline ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* at7_k = fresh b ~role:"validity_at7_k" ~index:0 site in
  let* at7 = fresh b ~role:"validity_at7" ~index:0 site in
  let* range_k = fresh b ~role:"validity_range_k" ~index:0 site in
  let* range = fresh b ~role:"validity_range" ~index:0 site in
  let* range_uc_k = fresh b ~role:"validity_range_unconstr_k" ~index:0 site in
  let* range_pair = fresh b ~role:"validity_range_pair" ~index:0 site in
  let* range_fields_k = fresh b ~role:"validity_range_fields_k" ~index:0 site in
  let* range_fields = fresh b ~role:"validity_range_fields" ~index:0 site in
  let* lower_data_k = fresh b ~role:"validity_lower_data_k" ~index:0 site in
  let* lower_data = fresh b ~role:"validity_lower_data" ~index:0 site in
  let* lower_k = fresh b ~role:"validity_lower_k" ~index:0 site in
  let* lower = fresh b ~role:"validity_lower" ~index:0 site in
  let* compare_k = fresh b ~role:"validity_compare_k" ~index:0 site in
  let* compare = fresh b ~role:"validity_compare" ~index:0 site in
  let* cn = context_names b site in
  let* after_field = tails b site ~from_var:cn.ti_fields ~n:7 ~k:at7_k in
  let core =
    Cps_builder.letcont sp at7_k [ at7 ]
      (Cps_builder.letcont sp range_k [ range ]
         (Cps_builder.letcont sp range_uc_k [ range_pair ]
            (Cps_builder.letcont sp range_fields_k [ range_fields ]
               (Cps_builder.letcont sp lower_data_k [ lower_data ]
                  (Cps_builder.letcont sp lower_k [ lower ]
                     (Cps_builder.letcont sp compare_k [ compare ]
                        (Cps_builder.if_ sp (v sp compare) success.body
                           (Cps_builder.error sp reject))
                        (Cps_builder.prim sp C.PLte
                           [ i sp deadline; v sp lower ] compare_k))
                     (Cps_builder.prim sp C.PUnIData [ v sp lower_data ] lower_k))
                  (Cps_builder.prim sp C.PHeadList [ v sp range_fields ] lower_data_k))
               (Cps_builder.prim sp C.PSndPair [ v sp range_pair ] range_fields_k))
            (Cps_builder.prim sp C.PUnConstrData [ v sp range ] range_uc_k))
         (Cps_builder.prim sp C.PHeadList [ v sp at7 ] range_k))
      after_field
  in
  let body =
    Cps_builder.letcont sp cn.sc_uc_k [ cn.sc_pair ]
      (Cps_builder.letcont sp cn.sc_snd_k [ cn.sc_fields ]
         (Cps_builder.letcont sp cn.txinfo_k [ cn.txinfo ]
            (Cps_builder.letcont sp cn.ti_uc_k [ cn.ti_pair ]
               (Cps_builder.letcont sp cn.ti_snd_k [ cn.ti_fields ] core
                  (Cps_builder.prim sp C.PSndPair [ v sp cn.ti_pair ] cn.ti_snd_k))
               (Cps_builder.prim sp C.PUnConstrData [ v sp cn.txinfo ] cn.ti_uc_k))
            (Cps_builder.prim sp C.PHeadList [ v sp cn.sc_fields ] cn.txinfo_k))
         (Cps_builder.prim sp C.PSndPair [ v sp cn.sc_pair ] cn.sc_snd_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] cn.sc_uc_k)
  in
  Ok (finish b body)

type loop_step_names = {
  next_k : string;
  next_xs : string;
  next_acc : string;
  output_tail_k : string;
  output_tail : string;
  head_k : string;
  head : string;
  txout_pair_k : string;
  txout_pair : string;
  addr_fields_k : string;
  addr_fields : string;
  addr_data_k : string;
  addr_data : string;
  addr_k : string;
  addr : string;
  rest_k : string;
  rest : string;
  value_data_k : string;
  value_data : string;
  value_pair_k : string;
  value_pair : string;
  value_fields_k : string;
  value_fields : string;
  lov_data_k : string;
  lov_data : string;
  lov_k : string;
  lov : string;
  eq_k : string;
  matches : string;
  add_k : string;
  acc2 : string;
}

type loop_names = {
  null_k : string;
  is_nil : string;
  step : loop_step_names option;
}

let allocate_loop_names b ~index ~is_last ~loop_site ~projection_site
    ~filter_site ~sum_site ~overflow_site =
  let null_site = if is_last then overflow_site else loop_site in
  let* null_k = fresh b ~role:"paid_loop_null_k" ~index null_site in
  let* is_nil = fresh b ~role:"paid_loop_is_nil" ~index null_site in
  if is_last then Ok { null_k; is_nil; step = None }
  else
    let* next_k = fresh b ~role:"paid_loop_next_k" ~index loop_site in
    let* next_xs = fresh b ~role:"paid_loop_next_xs" ~index loop_site in
    let* next_acc = fresh b ~role:"paid_loop_next_acc" ~index loop_site in
    let* output_tail_k = fresh b ~role:"paid_loop_tail_k" ~index loop_site in
    let* output_tail = fresh b ~role:"paid_loop_tail" ~index loop_site in
    let* head_k = fresh b ~role:"paid_loop_head_k" ~index loop_site in
    let* head = fresh b ~role:"paid_loop_head" ~index projection_site in
    let* txout_pair_k = fresh b ~role:"paid_projection_pair_k" ~index projection_site in
    let* txout_pair = fresh b ~role:"paid_projection_pair" ~index projection_site in
    let* addr_fields_k = fresh b ~role:"paid_projection_addr_fields_k" ~index projection_site in
    let* addr_fields = fresh b ~role:"paid_projection_addr_fields" ~index projection_site in
    let* addr_data_k = fresh b ~role:"paid_projection_addr_data_k" ~index projection_site in
    let* addr_data = fresh b ~role:"paid_projection_addr_data" ~index projection_site in
    let* addr_k = fresh b ~role:"paid_projection_addr_k" ~index projection_site in
    let* addr = fresh b ~role:"paid_projection_addr" ~index projection_site in
    let* rest_k = fresh b ~role:"paid_projection_rest_k" ~index projection_site in
    let* rest = fresh b ~role:"paid_projection_rest" ~index projection_site in
    let* value_data_k = fresh b ~role:"paid_projection_value_data_k" ~index projection_site in
    let* value_data = fresh b ~role:"paid_projection_value_data" ~index projection_site in
    let* value_pair_k = fresh b ~role:"paid_projection_value_pair_k" ~index projection_site in
    let* value_pair = fresh b ~role:"paid_projection_value_pair" ~index projection_site in
    let* value_fields_k = fresh b ~role:"paid_projection_value_fields_k" ~index projection_site in
    let* value_fields = fresh b ~role:"paid_projection_value_fields" ~index projection_site in
    let* lov_data_k = fresh b ~role:"paid_projection_lov_data_k" ~index projection_site in
    let* lov_data = fresh b ~role:"paid_projection_lov_data" ~index projection_site in
    let* lov_k = fresh b ~role:"paid_projection_lov_k" ~index projection_site in
    let* lov = fresh b ~role:"paid_projection_lov" ~index projection_site in
    let* eq_k = fresh b ~role:"paid_filter_equals_k" ~index filter_site in
    let* matches = fresh b ~role:"paid_filter_matches" ~index filter_site in
    let* add_k = fresh b ~role:"paid_sum_add_k" ~index sum_site in
    let* acc2 = fresh b ~role:"paid_sum_acc2" ~index sum_site in
    Ok
      { null_k; is_nil;
        step = Some
          { next_k; next_xs; next_acc; output_tail_k; output_tail; head_k;
            head; txout_pair_k; txout_pair; addr_fields_k; addr_fields;
            addr_data_k; addr_data; addr_k; addr; rest_k; rest; value_data_k;
            value_data; value_pair_k; value_pair; value_fields_k; value_fields;
            lov_data_k; lov_data; lov_k; lov; eq_k; matches; add_k; acc2 } }

let bounded_value_paid_to_at_least ~scope ~context_var
    ~beneficiary_credential ~minimum ~max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_scope scope in
  if minimum < 0 then
    error ~code:"A4G-E-MINIMUM" "A4g minimum must be non-negative"
  else if max_outputs < 0 || max_outputs > max_outputs_ceiling then
    error ~code:"A4G-E-MAX-OUTPUTS"
      (Printf.sprintf "A4g max_outputs must be between 0 and %d"
         max_outputs_ceiling)
  else
    let* b =
      builder ~scope ~context_var ~success
        [ loop_site; projection_site; filter_site; sum_site; threshold_site;
          overflow_site ]
    in
    let sp = span threshold_site in
    let* at2_k = fresh b ~role:"paid_outputs_at2_k" ~index:0 loop_site in
    let* at2 = fresh b ~role:"paid_outputs_at2" ~index:0 loop_site in
    let* outputs_data_k = fresh b ~role:"paid_outputs_data_k" ~index:0 projection_site in
    let* outputs_data = fresh b ~role:"paid_outputs_data" ~index:0 projection_site in
    let* outputs_k = fresh b ~role:"paid_outputs_list_k" ~index:0 projection_site in
    let* outputs = fresh b ~role:"paid_outputs_list" ~index:0 projection_site in
    let* acc0 = fresh b ~role:"paid_sum_identity" ~index:0 sum_site in
    let* threshold_k = fresh b ~role:"paid_threshold_k" ~index:0 threshold_site in
    let* threshold_acc = fresh b ~role:"paid_threshold_acc" ~index:0 threshold_site in
    let* threshold_result = fresh b ~role:"paid_threshold_result" ~index:0 threshold_site in
    let* threshold_ok = fresh b ~role:"paid_threshold_ok" ~index:0 threshold_site in
    let* loops =
      let rec alloc i acc =
        if i > max_outputs then Ok (List.rev acc)
        else
          let* n =
            allocate_loop_names b ~index:i ~is_last:(i = max_outputs)
              ~loop_site ~projection_site
              ~filter_site ~sum_site ~overflow_site
          in
          alloc (i + 1) (n :: acc)
      in
      alloc 0 []
    in
    let rec nth_opt xs n =
      match (xs, n) with
      | _, n when n < 0 -> None
      | [], _ -> None
      | x :: _, 0 -> Some x
      | _ :: rest, n -> nth_opt rest (n - 1)
    in
    let rec build index xs_var acc_var =
      match nth_opt loops index with
      | None -> error ~code:"A4G-E-INTERNAL" "A4g loop allocation is incomplete"
      | Some n ->
          let finish = Cps_builder.cont_app sp threshold_k [ v sp acc_var ] in
          let* nonempty =
            if index = max_outputs then Ok (Cps_builder.error sp overflow_reject)
            else
              match (n.step, nth_opt loops (index + 1)) with
              | None, _ ->
                  error ~code:"A4G-E-INTERNAL"
                    "A4g non-sentinel loop allocation is incomplete"
              | Some _, None ->
                  Ok (Cps_builder.error sp "A4g internal loop allocation")
              | Some s, Some _next_n ->
                  let next_k = s.next_k in
                  let next_xs = s.next_xs in
                  let next_acc = s.next_acc in
                  let* next_body = build (index + 1) next_xs next_acc in
                  let false_branch =
                    Cps_builder.cont_app sp next_k
                      [ v sp s.output_tail; v sp acc_var ]
                  in
                  let true_next =
                    Cps_builder.cont_app sp next_k
                      [ v sp s.output_tail; v sp s.acc2 ]
                  in
                  let true_branch =
                    Cps_builder.letcont sp s.add_k [ s.acc2 ] true_next
                      (Cps_builder.prim sp C.PAdd
                         [ v sp acc_var; v sp s.lov ] s.add_k)
                  in
                  (* The only result-producing branch is the projection;
                     malformed teaching data naturally reaches the runtime
                     builtin error rather than a host verdict. *)
                  Ok (Cps_builder.letcont sp next_k [ next_xs; next_acc ] next_body
                    (Cps_builder.letcont sp s.output_tail_k [ s.output_tail ]
                    (Cps_builder.letcont sp s.head_k [ s.head ]
                    (Cps_builder.letcont sp s.txout_pair_k [ s.txout_pair ]
                       (Cps_builder.letcont sp s.addr_fields_k [ s.addr_fields ]
                          (Cps_builder.letcont sp s.addr_data_k [ s.addr_data ]
                             (Cps_builder.letcont sp s.addr_k [ s.addr ]
                                (Cps_builder.letcont sp s.rest_k [ s.rest ]
                                   (Cps_builder.letcont sp s.value_data_k [ s.value_data ]
                                      (Cps_builder.letcont sp s.value_pair_k [ s.value_pair ]
                                         (Cps_builder.letcont sp s.value_fields_k [ s.value_fields ]
                                            (Cps_builder.letcont sp s.lov_data_k [ s.lov_data ]
                                               (Cps_builder.letcont sp s.lov_k [ s.lov ]
                                                  (Cps_builder.letcont sp s.eq_k [ s.matches ]
                                                     (Cps_builder.if_ sp (v sp s.matches)
                                                        true_branch false_branch)
                                                     (Cps_builder.prim sp C.PEqualsByteString
                                                        [ bytes sp beneficiary_credential; v sp s.addr ] s.eq_k))
                                                  (Cps_builder.prim sp C.PUnIData
                                                     [ v sp s.lov_data ] s.lov_k))
                                               (Cps_builder.prim sp C.PHeadList
                                                  [ v sp s.value_fields ] s.lov_data_k))
                                            (Cps_builder.prim sp C.PSndPair
                                               [ v sp s.value_pair ] s.value_fields_k))
                                         (Cps_builder.prim sp C.PUnConstrData
                                            [ v sp s.value_data ] s.value_pair_k))
                                      (Cps_builder.prim sp C.PHeadList
                                         [ v sp s.rest ] s.value_data_k))
                                   (Cps_builder.prim sp C.PTailList
                                      [ v sp s.addr_fields ] s.rest_k))
                             (Cps_builder.prim sp C.PUnBData
                                [ v sp s.addr_data ] s.addr_k))
                             (Cps_builder.prim sp C.PHeadList
                                [ v sp s.addr_fields ] s.addr_data_k))
                          (Cps_builder.prim sp C.PSndPair
                             [ v sp s.txout_pair ] s.addr_fields_k))
                       (Cps_builder.prim sp C.PUnConstrData
                          [ v sp s.head ] s.txout_pair_k))
                    (Cps_builder.prim sp C.PHeadList [ v sp xs_var ] s.head_k))
                    (Cps_builder.prim sp C.PTailList [ v sp xs_var ]
                       s.output_tail_k)))
          in
          Ok (Cps_builder.letcont sp n.null_k [ n.is_nil ]
            (Cps_builder.if_ sp (v sp n.is_nil) finish nonempty)
            (Cps_builder.prim sp C.PNullList [ v sp xs_var ] n.null_k))
    in
    let* loop_body = build 0 outputs acc0 in
    let loop_body = Cps_builder.let_ sp acc0 (i sp 0) loop_body in
    let* cn = context_names b loop_site in
    let* output_tail = tails b loop_site ~from_var:cn.ti_fields ~n:2 ~k:at2_k in
    let output_core =
      Cps_builder.letcont sp at2_k [ at2 ]
        (Cps_builder.letcont sp outputs_data_k [ outputs_data ]
           (Cps_builder.letcont sp outputs_k [ outputs ]
              loop_body
              (Cps_builder.prim sp C.PUnListData [ v sp outputs_data ] outputs_k))
           (Cps_builder.prim sp C.PHeadList [ v sp at2 ] outputs_data_k))
        output_tail
    in
    (* The threshold continuation is outside the fold.  Every null branch
       jumps here with its current accumulator; the overflow branch errors
       before any head/projection of element M+1. *)
    let core =
      Cps_builder.letcont sp threshold_k [ threshold_acc ]
        (Cps_builder.letcont sp threshold_ok [ threshold_result ]
           (Cps_builder.if_ sp (v sp threshold_result) success.body
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PLte
              [ i sp minimum; v sp threshold_acc ] threshold_ok))
        output_core
    in
    let body =
      Cps_builder.letcont sp cn.sc_uc_k [ cn.sc_pair ]
        (Cps_builder.letcont sp cn.sc_snd_k [ cn.sc_fields ]
           (Cps_builder.letcont sp cn.txinfo_k [ cn.txinfo ]
              (Cps_builder.letcont sp cn.ti_uc_k [ cn.ti_pair ]
                 (Cps_builder.letcont sp cn.ti_snd_k [ cn.ti_fields ] core
                    (Cps_builder.prim sp C.PSndPair [ v sp cn.ti_pair ] cn.ti_snd_k))
                 (Cps_builder.prim sp C.PUnConstrData [ v sp cn.txinfo ] cn.ti_uc_k))
              (Cps_builder.prim sp C.PHeadList [ v sp cn.sc_fields ] cn.txinfo_k))
           (Cps_builder.prim sp C.PSndPair [ v sp cn.sc_pair ] cn.sc_snd_k))
        (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] cn.sc_uc_k)
    in
    Ok (finish b body)

let term fragment = fragment.body

let to_source_map_locs ~output_file fragment =
  if String.trim output_file = "" then
    error ~code:"A4G-E-OUTPUT-FILE" "A4g output_file must not be empty"
  else
    let loc_map = List.map (fun e -> (e.name, e.loc)) fragment.evidence in
    let use_locs =
      List.filter_map
        (fun e -> if e.use_site then Some (e.name, e.loc) else None)
        fragment.evidence
    in
    let use_site_names =
      List.filter_map (fun e -> if e.use_site then Some e.name else None)
        fragment.evidence
    in
    Ok Backend_input.{ loc_map; use_locs; use_site_names; output_file }
