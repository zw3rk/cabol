(* Synthetic D1 authorities live only in this non-installed test executable. *)

module Core = Driver_d1_core_testable

type profile_id = Profile_id of string

type slot = {
  id : string;
  kind : Core.slot_kind option;
  cardinality : int;
  leaf : string option;
}

type template_token = Fixed of string | Bound of string

type authority = {
  id : profile_id;
  suffix : string;
  cases : Core.case_class list;
  slots : slot array;
  template : template_token array;
  executable : string;
  digest : string;
}

type binding = { slot : slot; values : string array }
type invocation = string array

let source id = { id; kind=Some Core.Case_source; cardinality=1; leaf=None }
let file id = { id; kind=Some Core.Root_relative_file; cardinality=1; leaf=None }
let args id count = { id; kind=Some Core.Whole_tokens; cardinality=count; leaf=None }
let output id leaf = { id; kind=Some Core.Private_output; cardinality=1; leaf=Some leaf }

let compile =
  let source = source "source" and uplc = output "uplc" "contract.uplc"
  and map = output "map" "contract.uplc.map" in
  { id=Profile_id "test.compile"; suffix=".pascard";
    cases=[`Positive; `Negative; `Invalid]; slots=[|source; uplc; map|];
    executable="tool";
    digest=String.make 64 '1';
    template=[|Fixed "tool"; Fixed "contract"; Fixed "compile";
              Fixed "--validator"; Fixed "Vesting"; Fixed "--source";
              Bound "source"; Fixed "--out"; Bound "uplc";
              Fixed "--map"; Bound "map"|] }

let flagship =
  let source = source "source" and uplc = output "uplc" "flagship.uplc" in
  { id=Profile_id "test.flagship"; suffix=".karda";
    cases=[`Positive; `Negative]; slots=[|source; uplc|]; executable="tool";
    digest=String.make 64 '2';
    template=[|Fixed "tool"; Fixed "compile"; Fixed "--flagship";
              Fixed "fc03"; Bound "source"; Fixed "-o"; Bound "uplc"|] }

let native =
  let source = source "source" and fixture = file "fixture" in
  { id=Profile_id "test.native"; suffix=".clog";
    cases=[`Positive; `Negative]; slots=[|source; fixture|]; executable="tool";
    digest=String.make 64 '3';
    template=[|Fixed "tool"; Fixed "--native"; Fixed "bounded-auth";
              Fixed "eval"; Bound "source"; Fixed "--fixture";
              Bound "fixture"|] }

let arguments =
  let source = source "source" and arguments = args "arguments" 2 in
  { id=Profile_id "test.arguments"; suffix=".abas";
    cases=[`Positive]; slots=[|source; arguments|]; executable="tool";
    digest=String.make 64 '4';
    template=[|Fixed "tool"; Fixed "program"; Fixed "check"; Bound "source";
              Fixed "--argument"; Bound "arguments"|] }

let simple_profile id digest slots template =
  { id=Profile_id id; suffix=".pascard"; cases=[`Positive]; slots;
    template; executable="tool"; digest }

let collision =
  let source = source "source" and left = output "left" "same.uplc"
  and right = output "right" "same.uplc" in
  simple_profile "test.collision" (String.make 64 '5') [|source; left; right|]
    [|Fixed "tool"; Bound "source"; Bound "left"; Bound "right"|]

let bad_contract =
  let source = { (source "source") with kind=None } in
  simple_profile "test.bad-contract" (String.make 64 '6') [|source|]
    [|Fixed "tool"; Bound "source"|]

let bad_slot_id =
  let source = source ".bad" in
  simple_profile "test.bad-slot-id" (String.make 64 '7') [|source|]
    [|Fixed "tool"; Bound ".bad"|]

let bad_cardinality =
  let source = { (source "source") with cardinality=2 } in
  simple_profile "test.bad-cardinality" (String.make 64 '8') [|source|]
    [|Fixed "tool"; Bound "source"|]

let zero_cardinality =
  let source = source "source" and arguments = args "arguments" 0 in
  simple_profile "test.zero-cardinality" (String.make 64 'c') [|source; arguments|]
    [|Fixed "tool"; Bound "source"; Bound "arguments"|]

let bad_leaf =
  let source = source "source" and output = output "uplc" "../escape" in
  simple_profile "test.bad-leaf" (String.make 64 '9') [|source; output|]
    [|Fixed "tool"; Bound "source"; Bound "uplc"|]

let bad_digest =
  let source = source "source" in
  simple_profile "test.bad-digest" "not-a-sha256" [|source|]
    [|Fixed "tool"; Bound "source"|]

let bad_argv_nul =
  let source = source "source" in
  simple_profile "test.bad-argv-nul" (String.make 64 'a') [|source|]
    [|Fixed "tool"; Fixed "bad\000token"; Bound "source"|]

let duplicate_slot =
  let left = source "source" and right = output "source" "out.uplc" in
  simple_profile "test.duplicate-slot" (String.make 64 'b') [|left; right|]
    [|Fixed "tool"; Bound "source"|]

let profiles = [compile; flagship; native; arguments; collision; bad_contract;
                bad_slot_id; bad_cardinality; bad_leaf; bad_digest;
                bad_argv_nul; duplicate_slot; zero_cardinality]

module Authority = struct
  type nonrec profile_id = profile_id
  type nonrec authority = authority
  type nonrec slot = slot
  type nonrec binding = binding
  type nonrec invocation = invocation

  let profile_id_of_string value =
    if List.exists (fun profile -> let Profile_id id = profile.id in String.equal id value) profiles
    then Some (Profile_id value)
    else if Core.is_id value then Some (Profile_id value)
    else None

  let profile_id_to_string (Profile_id value) = value

  let lookup (Profile_id value) =
    List.find_opt (fun profile -> let Profile_id id = profile.id in String.equal id value) profiles

  let source_suffix profile = profile.suffix
  let accepts_case_class profile value = List.mem value profile.cases
  let slots profile = Array.copy profile.slots
  let profile_digest profile = profile.digest
  let slot_id (slot : slot) =
    Core.require_slot_id "invalid-profile-slot-id" "profile.slot" slot.id
    |> Result.to_option
  let slot_kind (slot : slot) = slot.kind
  let slot_cardinality (slot : slot) = slot.cardinality
  let output_leaf (slot : slot) = slot.leaf
  let executable_token profile = profile.executable

  let bind expected slot values =
    if slot.kind = Some expected && Array.length values = slot.cardinality
    then Some { slot; values=Array.copy values }
    else None

  let case_source_binding slot path = bind Core.Case_source slot [|path|]
  let root_file_binding slot path = bind Core.Root_relative_file slot [|path|]
  let whole_tokens_binding slot values = bind Core.Whole_tokens slot values
  let private_output_binding slot path = bind Core.Private_output slot [|path|]

  let instantiate profile case_class bindings =
    if not (accepts_case_class profile case_class)
       || Array.length bindings <> Array.length profile.slots then None
    else
      let table = Hashtbl.create (Array.length bindings) in
      Array.iter (fun binding -> Hashtbl.add table binding.slot.id binding.values) bindings;
      let argv = ref [] in
      let ok = ref true in
      Array.iter (function
          | Fixed token -> argv := token :: !argv
          | Bound id ->
              match Hashtbl.find_opt table id with
              | None -> ok := false
              | Some values ->
                  Array.iter (fun value -> argv := value :: !argv) values)
        profile.template;
      if !ok then Some (Array.of_list (List.rev !argv)) else None

  let invocation_argv value = Array.copy value
end

module Driver = Core.Make (Authority)
