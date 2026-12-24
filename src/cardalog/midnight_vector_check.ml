module S = Midnight_syntax
module T = Midnight_syntax
module B = Cabol_midnight.Bounded_vector_input
module C = Cabol_midnight.Checked_input

exception Refusal of S.span * string * string

let to_span (at : S.span) : C.span = {
  C.filename = at.start_pos.filename; line_start = at.start_pos.line;
  col_start = max 0 (at.start_pos.column - 1); line_end = at.end_pos.line;
  col_end = max 0 (at.end_pos.column - 1) }
let to_bspan (at : S.span) : B.span = {
  B.filename = at.start_pos.filename; line_start = at.start_pos.line;
  col_start = max 0 (at.start_pos.column - 1); line_end = at.end_pos.line;
  col_end = max 0 (at.end_pos.column - 1) }
let diagnostic at code message = Error [{ C.code; message; span = to_span at }]

let claims_source ~filename ~source =
  match S.parse ~filename source with
  | Error _ -> false
  | Ok program ->
      let directives = List.filter_map (fun (s : S.statement S.located) ->
        match s.node with T.Directive d -> Some d | _ -> None) program in
      List.exists (fun (d : S.directive) -> d.name.node = "new_ledger") directives
      && List.exists (fun (d : S.directive) -> d.name.node = "argument" &&
        List.exists (fun (term : S.term S.located) -> match term.node with
          | T.Call (name, _) -> name.node = "vector" | _ -> false) d.arguments) directives

let check_source ~filename ~source =
  let bad at code message = raise (Refusal (at, code, message)) in
  let node (term : S.term S.located) = term.node in
  let atom term = match node term with T.Atom x -> x | _ -> bad term.span "CARDALOG-MIDNIGHT-VECTOR-TERM" "Expected an atom" in
  let integer term = match node term with T.Integer n when Z.fits_int n -> Z.to_int n | _ -> bad term.span "CARDALOG-MIDNIGHT-VECTOR-TERM" "Expected a small integer literal" in
  let indicator (term : S.term S.located) = match node term with
    | T.Indicator (name, arity) when Z.fits_int arity -> name, Z.to_int arity
    | _ -> bad term.span "CARDALOG-MIDNIGHT-VECTOR-ENTRY" "Expected a predicate indicator" in
  let directive_indicator (d : S.directive) = match d.arguments with
    | first :: _ -> indicator first
    | [] -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-ENTRY" "Missing predicate indicator" in
  match S.parse ~filename source with
  | Error e -> diagnostic e.span "CARDALOG-MIDNIGHT-VECTOR-SYNTAX" e.message
  | Ok program ->
    let statements = List.map (fun (s:S.statement S.located)->s.node) program in
    let directives = List.filter_map (function T.Directive d->Some d|_->None) statements in
    let clauses = List.filter_map (function T.Clause c->Some c|_->None) statements in
    let by name = List.filter (fun (d:S.directive) -> d.name.node=name) directives in
  let fallback = match program with s::_ -> s.span | [] ->
      let point : T.position = {filename;line=1;column=1} in
      ({start_pos=point;end_pos=point} : T.span) in
    try
      let allowed = ["module";"use_module";"target";"new_ledger";"predicate";"argument";"determinism";"public_input";"write_after_success";"read_after_success";"return_after_success";"entry"] in
      List.iter (fun (d:S.directive) -> if not (List.mem d.name.node allowed) then bad d.span "CARDALOG-MIDNIGHT-VECTOR-DIRECTIVE" ("Unsupported vector directive " ^ d.name.node)) directives;
      let directive_arities = ["module",2;"use_module",1;"target",1;"new_ledger",3;
        "predicate",1;"argument",4;"determinism",2;"public_input",4;
        "write_after_success",5;"read_after_success",3;"return_after_success",3;"entry",2] in
      List.iter (fun (d:S.directive) ->
        match List.assoc_opt d.name.node directive_arities with
        | Some expected when List.length d.arguments=expected -> ()
        | Some expected -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-DIRECTIVE-ARITY"
            (Printf.sprintf "%s/%d requires exactly %d argument(s)" d.name.node expected expected)
        | None -> ()) directives;
      (match List.find_opt (function T.Query (_,_) -> true | _ -> false) statements with
       | Some (T.Query (_,span)) -> bad span "CARDALOG-MIDNIGHT-VECTOR-QUERY" "Queries are not vector contract entries"
       | _ -> ());
      let one name = match by name with
        | [d] -> d
        | d::_ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-DIRECTIVE" (name ^ " occurs more than once")
        | [] -> bad fallback "CARDALOG-MIDNIGHT-VECTOR-DIRECTIVE" ("Missing " ^ name) in
      let module_decl=one "module" in
      let module_name, exports = match module_decl.arguments with
        | [name; exports] -> atom name, (match node exports with
            | T.List xs -> List.map indicator xs
            | _ -> bad exports.span "CARDALOG-MIDNIGHT-VECTOR-EXPORT" "Module exports are a predicate list")
        | _ -> bad module_decl.span "CARDALOG-MIDNIGHT-VECTOR-MODULE" "module/2 declares the contract and exported entries" in
      (match (one "use_module").arguments with
       | [{node=T.Atom "midnight_zkir_v1";_}] -> ()
       | _ -> bad (one "use_module").span "CARDALOG-MIDNIGHT-VECTOR-TARGET" "Vector source uses midnight_zkir_v1");
      (match (one "target").arguments with
       | [{node=T.Atom "midnight_zkir_v1";_}] -> ()
       | _ -> bad (one "target").span "CARDALOG-MIDNIGHT-VECTOR-TARGET" "Vector target is midnight_zkir_v1");
      let ledgers=by "new_ledger" in
      let ledger=match ledgers with
        | [d] -> d
        | d::_ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-LEDGER" "Exactly one scalar ledger is supported"
        | [] -> bad fallback "CARDALOG-MIDNIGHT-VECTOR-LEDGER" "Missing scalar ledger" in
      (match ledger.arguments with
       | [_name;ty;init] when atom ty="uint64" && integer init=0 -> ()
       | _ -> bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-LEDGER" "new_ledger(counter,uint64,0) declares the scalar ledger");
      let ledger_name=atom (List.hd ledger.arguments) in
      let predicates=List.map directive_indicator (by "predicate") in
      List.iter (fun (d:S.directive) -> if List.length d.arguments<>1 then bad d.span "CARDALOG-MIDNIGHT-VECTOR-ENTRY" "predicate/1 declares one entry indicator") (by "predicate");
      if predicates=[] || List.length predicates<>List.length (List.sort_uniq compare predicates) then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-ENTRY" "At least one uniquely declared predicate is required";
      if List.sort compare exports<>List.sort compare predicates then
        bad module_decl.span "CARDALOG-MIDNIGHT-VECTOR-EXPORT" "Module exports exactly the declared entry predicates";
      let exact_predicates name =
        let actual=List.map directive_indicator (by name) in
        if List.sort compare actual<>List.sort compare predicates then
          bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-ENTRY" (name ^ " directives match every predicate indicator") in
      List.iter exact_predicates ["determinism";"entry"];
      List.iter (fun (d:S.directive) -> match d.arguments with
        | [_;{node=T.Atom "det";_}] -> ()
        | _ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-DETERMINISM" "Every vector entry is deterministic") (by "determinism");
      List.iter (fun (d:S.directive) -> match d.arguments with
        | [_;{node=T.Atom "uint64";_}] -> ()
        | _ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-RESULT" "Every entry returns one scalar Uint64") (by "entry");
      let vector_arguments=List.filter (fun (d:S.directive) -> d.name.node="argument" && List.exists (fun x->match node x with T.Call(fn,_)->fn.node="vector"|_->false) d.arguments) directives in
      let vector_public=List.filter (fun (d:S.directive) -> d.name.node="public_input" && List.exists (fun x->match node x with T.Call(fn,_)->fn.node="vector"|_->false) d.arguments) directives in
      if List.length (by "argument")<>List.length vector_arguments || List.length (by "public_input")<>List.length vector_public then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "Only fixed public vector arguments are supported";
      let vector_names=ref [] in
      List.iter (fun (d:S.directive) -> match d.arguments with
        | [pred;pos;{node=T.Call(fn,[ty;count]);_};direction] ->
            let key=indicator pred in
            if not (List.mem key predicates) || snd key<>1 || integer pos<>1 || fn.node<>"vector" || atom ty<>"uint64" || integer count<>2 || atom direction<>"in" then
              bad d.span "CARDALOG-MIDNIGHT-VECTOR-TYPE" "Argument is a fixed public vector(uint64,2) input"
        | _ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-TYPE" "argument/4 declares a fixed vector input") vector_arguments;
      List.iter (fun (d:S.directive) -> if List.length d.arguments<>4 then bad d.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "argument/4 has four typed fields") vector_arguments;
      if List.length vector_arguments<>List.length vector_public then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "Each vector argument has one public input declaration";
      List.iter (fun (d:S.directive) -> match d.arguments with
        | [pred;pos;name;{node=T.Call(fn,[ty;count]);_}] ->
            let key=indicator pred in
            if not (List.mem key predicates) || snd key<>1 || integer pos<>1 || fn.node<>"vector" || atom ty<>"uint64" || integer count<>2 then
              bad d.span "CARDALOG-MIDNIGHT-VECTOR-TYPE" "Public input type is vector(uint64,2)";
            vector_names := atom name :: !vector_names
        | _ -> bad d.span "CARDALOG-MIDNIGHT-VECTOR-TYPE" "public_input/4 declares a public vector") vector_public;
      List.iter (fun (d:S.directive) -> if List.length d.arguments<>4 then bad d.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "public_input/4 has four typed fields") vector_public;
      let vector_name=match !vector_names with
        | name::rest when List.for_all (String.equal name) rest -> name
        | _ -> bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-NAME" "Every vector entry shares one public input name" in
      let vector_predicates=List.map directive_indicator vector_arguments in
      if List.length vector_predicates<>List.length (List.sort_uniq compare vector_predicates) then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-ARGUMENT" "Each entry has at most one vector argument";
      let scalar_entries=List.filter (fun (_,arity)->arity=0) predicates in
      if List.exists (fun (_,arity)->arity<>0 && arity<>1) predicates then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-ARITY" "Entries take zero arguments or one bounded vector";
      if List.length scalar_entries + List.length vector_predicates<>List.length predicates then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-ARGUMENT" "Every unary entry takes the fixed public vector and nullary entries take none";
      let public_keys=List.map directive_indicator (by "public_input") in
      if List.sort compare public_keys<>List.sort compare vector_predicates then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "Public vector declarations match exactly the vector arguments";
      let facts=List.map (fun (clause:S.clause) ->
        let key,args=match clause.head.node with
          | T.Atom name -> (name,0),[]
          | T.Call (name,args) -> (name.node,List.length args),args
          | _ -> bad clause.span "CARDALOG-MIDNIGHT-VECTOR-FACT" "Expected a declared entry fact" in
        if clause.body<>[] || not (List.mem key predicates) then bad clause.span "CARDALOG-MIDNIGHT-VECTOR-FACT" "Entry clauses are groundable facts for declared predicates";
        let expected_args=if snd key=0 then [] else args in
        if List.length expected_args<>snd key || List.exists (fun (arg:S.term S.located)->match arg.node with T.Variable _->false|_->true) expected_args then
          bad clause.span "CARDALOG-MIDNIGHT-VECTOR-FACT" "Entry facts use their declared public variables";
        key) clauses in
      if List.sort compare facts<>List.sort compare predicates then
        bad ledger.span "CARDALOG-MIDNIGHT-VECTOR-FACT" "Every declared predicate has exactly one matching entry fact";
      let writes=by "write_after_success" and reads=by "read_after_success" and returns=by "return_after_success" in
      let validate_effect_owners (kind:string) (effects:S.directive list) =
        List.iter (fun (d:S.directive) ->
          let key=directive_indicator d in
          if not (List.mem key predicates) then
            bad d.span "CARDALOG-MIDNIGHT-VECTOR-EFFECT-OWNER"
              (kind ^ " names an undeclared entry predicate")) effects in
      validate_effect_owners "write_after_success" writes;
      validate_effect_owners "read_after_success" reads;
      validate_effect_owners "return_after_success" returns;
      let index_of_selector (term:S.term S.located) = match node term with
        | T.Call (fn,[array;index]) when fn.node="element" ->
            (match node array with
             | T.Call (argument,[position]) when argument.node="argument" && integer position=1 ->
                 (match integer index with 0->B.First|1->B.Second|_->bad index.span "CARDALOG-MIDNIGHT-VECTOR-INDEX" "Static vector index is 0 or 1")
             | _ -> bad array.span "CARDALOG-MIDNIGHT-VECTOR-INDEX" "Element selector uses argument(1)")
        | _ -> bad term.span "CARDALOG-MIDNIGHT-VECTOR-INDEX" "Expected element(argument(1),0|1)" in
      let before (left:S.span) (right:S.span) =
        let pos (p:T.position)=p.line,p.column in pos left.start_pos < pos right.start_pos in
      let by_entry (ds:S.directive list) key = List.filter (fun (d:S.directive) -> try directive_indicator d=key with _->false) ds in
      let count_exact ds count span label = if List.length ds<>count then bad span "CARDALOG-MIDNIGHT-VECTOR-EFFECT" (Printf.sprintf "%s has %d effect(s), expected %d" label (List.length ds) count) in
      let entries=List.map (fun ((name,arity) as key) ->
        let entry_directive=List.find (fun d->directive_indicator d=key) (by "entry") in
        let operation,write_target,return_name,vector_operand,vector_length,span = if arity=0 then begin
          let rs=by_entry reads key in count_exact rs 1 entry_directive.span "Read-only entry";
          count_exact (by_entry writes key) 0 entry_directive.span "Read-only entry";
          count_exact (by_entry returns key) 0 entry_directive.span "Read-only entry";
          match (List.hd rs).arguments with
           | [_;cell;once] when atom cell=ledger_name && atom once="once" ->
               B.Read_ledger,None,ledger_name,None,None,(List.hd rs).span
           | _ -> bad (List.hd rs).span "CARDALOG-MIDNIGHT-VECTOR-READ" "Read-only entry reads the scalar ledger"
        end else begin
          if not (List.mem key vector_predicates) then bad entry_directive.span "CARDALOG-MIDNIGHT-VECTOR-INPUT" "Unary entry declares its vector input";
          let ws=by_entry writes key in count_exact ws 1 entry_directive.span "Vector setter";
          let write=List.hd ws in
          let selected=match write.arguments with
            | [_;cell;value;once;disclosed] ->
                if atom cell<>ledger_name || atom once<>"once" || atom disclosed<>"disclosed" then bad write.span "CARDALOG-MIDNIGHT-VECTOR-WRITE" "One disclosed write targets the scalar ledger";
                index_of_selector value
            | _ -> bad write.span "CARDALOG-MIDNIGHT-VECTOR-WRITE" "write_after_success has five arguments" in
          let rs=by_entry reads key and rets=by_entry returns key in
          (match rs,rets with
           | [read],[] ->
               (match read.arguments with [_;cell;once] when atom cell=ledger_name && atom once="once" -> () | _ -> bad read.span "CARDALOG-MIDNIGHT-VECTOR-READ" "Scalar read names the declared ledger");
               if not (before write.span read.span) then bad write.span "CARDALOG-MIDNIGHT-VECTOR-ORDER" "Write precedes the scalar ledger read";
               B.Set_from_vector {index=selected;result=B.Ledger_read},Some ledger_name,ledger_name,Some vector_name,Some 2,read.span
           | [],[ret] ->
               (match ret.arguments with [_;value;once] when index_of_selector value=selected && atom once="once" -> () | _ -> bad ret.span "CARDALOG-MIDNIGHT-VECTOR-RETURN" "Entry returns the same selected scalar element that it writes");
               if not (before write.span ret.span) then bad write.span "CARDALOG-MIDNIGHT-VECTOR-ORDER" "Write precedes its scalar result";
               B.Set_from_vector {index=selected;result=B.Selected_element},Some ledger_name,vector_name,Some vector_name,Some 2,ret.span
           | _ -> bad entry_directive.span "CARDALOG-MIDNIGHT-VECTOR-RETURN" "Vector setter has either one direct result or one scalar ledger read")
        end in
        {B.name=name;operation;write_target;return_name;vector_operand;vector_length;span=to_bspan span}) predicates in
      let contract:B.contract={frontend="cardalog";name=module_name;
        target=B.Midnight_zkir_v1;ledger_name;ledger_span=to_bspan ledger.span;vector_name;vector_span=to_bspan ledger.span;
        entries;span=to_bspan fallback} in
      (match B.check contract with
       | Ok checked -> Ok checked
       | Error ds -> Error(List.map (fun (d:B.diagnostic)->{C.code=d.code;message=d.message;span={C.filename=d.span.filename;line_start=d.span.line_start;col_start=d.span.col_start;line_end=d.span.line_end;col_end=d.span.col_end}}) ds))
    with Refusal (span,code,message) -> diagnostic span code message
