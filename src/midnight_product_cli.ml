type common = {
  profile_path : string option; network : string option;
  state_directory : string option; witness_config_path : string option;
  timeout_seconds : int option; json : bool;
  zkir_version : string option; ledger_version : string option;
  ir_major : int option;
}
type contract_action = Read | Describe
  | Call of { entrypoint : string; arguments : string list;
              arguments_file : string option }
type command =
  | Check of { path : string; scenarios_file : string option;
               copy_dirs : string list; common : common }
  | Deploy of { bundle : string; common : common }
  | Contract of { address : string; package : string option;
                  action : contract_action; common : common }
  | Transaction of { operation_id : string; resume : bool; common : common }
type parse_result = Unhandled | Parsed of command | Help of string | Error of string
let help = {|Midnight product commands:
  cabol check SOURCE.cabol [-I DIR]
  cabol check BUNDLE [--prove SCENARIOS.json]
  cabol deploy BUNDLE [--json]
  cabol contract ADDRESS ENTRYPOINT [ARGS...] [--args ARGS.json]
  cabol contract ADDRESS --read | --describe
  cabol transaction OPERATION-ID status | resume

Options:
  --profile PATH          Explicit network/tool profile
  --network NAME          Select a network; never infer it from an address
  --state-dir PATH        Local registry, encrypted state, and recovery journal
  --witness-config PATH   Explicit local witness configuration
  --timeout SECONDS       Positive bounded operation deadline (at most 86400)
  --zkir-version VERSION  Explicit ZKIR version (2.1.0 default; 3.0/3.1 need v9 profile)
  --ledger-version VERSION Explicit ledger version (8.0.3 default; 9.1.0.x need v9 profile)
  --ir-major N            Explicit IR major (2 default; 3 needs v9 profile)
  --package PATH          Checked bundle for an unregistered contract address
  --json                  Machine-readable result or deployment receipt
  --                      Treat remaining call arguments literally

Offline checks do not unlock a wallet. Default deployment output is the
confirmed contract address only. Pending operations can be observed or
reconciled with transaction status/resume; resume never repeats a submission.
|}
let common = function
  | Check x -> x.common | Deploy x -> x.common
  | Contract x -> x.common | Transaction x -> x.common
exception Invalid of string
exception Show_help

let parse args =
  match args with
  | ("check" | "deploy" | "contract" | "transaction" as name) :: rest ->
      (try
         let profile_path = ref None and network = ref None in
         let state_directory = ref None and witness_config_path = ref None in
         let timeout_seconds = ref None and json = ref false in
        let zkir_version = ref None and ledger_version = ref None and ir_major = ref None in
         let package = ref None and scenarios_file = ref None in
         let arguments_file = ref None and copy_dirs = ref [] in
         let read = ref false and describe = ref false in
         let positional = ref [] and seen = Hashtbl.create 12 in
         let bad message = raise (Invalid message) in
         let once option =
           if Hashtbl.mem seen option then bad ("Duplicate option " ^ option);
           Hashtbl.add seen option ()
         in
         let only command option =
           if name <> command then bad (option ^ " is unavailable for this command")
         in
         let value option = function
           | v :: remaining when v <> "" &&
               not (String.starts_with ~prefix:"--" v) -> v, remaining
           | _ -> bad ("Missing value for " ^ option)
         in
         let text option target remaining =
           once option;
           let v, remaining = value option remaining in
           target := Some v;
           remaining
         in
         let rec collect = function
           | [] -> ()
           | "--" :: remaining -> positional := List.rev_append remaining !positional
           | ("--help" | "-h") :: _ -> raise Show_help
           | "--profile" :: remaining -> collect (text "--profile" profile_path remaining)
           | "--network" :: remaining -> collect (text "--network" network remaining)
           | "--state-dir" :: remaining -> collect (text "--state-dir" state_directory remaining)
           | "--witness-config" :: remaining ->
               collect (text "--witness-config" witness_config_path remaining)
           | "--timeout" :: remaining ->
               once "--timeout";
               let v, remaining = value "--timeout" remaining in
               (match int_of_string_opt v with
                | Some seconds when seconds > 0 && seconds <= 86400 ->
                    timeout_seconds := Some seconds
                | _ -> bad "--timeout requires a positive whole number at most 86400");
               collect remaining
           | "--zkir-version" :: remaining ->
              once "--zkir-version";
              let v, remaining = value "--zkir-version" remaining in
              if String.trim v = "" then bad "--zkir-version requires a nonempty version";
              zkir_version := Some (String.trim v);
              collect remaining
          | "--ledger-version" :: remaining ->
              once "--ledger-version";
              let v, remaining = value "--ledger-version" remaining in
              if String.trim v = "" then bad "--ledger-version requires a nonempty version";
              ledger_version := Some (String.trim v);
              collect remaining
          | "--ir-major" :: remaining ->
              once "--ir-major";
              let v, remaining = value "--ir-major" remaining in
              (match int_of_string_opt (String.trim v) with
               | Some n when n = 2 || n = 3 -> ir_major := Some n
               | _ -> bad "--ir-major requires 2 or 3");
              collect remaining
          | "--json" :: remaining -> once "--json"; json := true; collect remaining
           | "--package" :: remaining ->
               only "contract" "--package";
               collect (text "--package" package remaining)
           | "--args" :: remaining ->
               only "contract" "--args";
               collect (text "--args" arguments_file remaining)
           | "--prove" :: remaining ->
               only "check" "--prove";
               collect (text "--prove" scenarios_file remaining)
           | "-I" :: remaining ->
               only "check" "-I";
               let v, remaining = value "-I" remaining in
               copy_dirs := v :: !copy_dirs;
               collect remaining
           | "--read" :: remaining ->
               only "contract" "--read"; once "--read"; read := true; collect remaining
           | "--describe" :: remaining ->
               only "contract" "--describe"; once "--describe";
               describe := true; collect remaining
           | v :: _ when String.starts_with ~prefix:"-" v -> bad "Unknown option"
           | v :: remaining ->
               if v = "" then bad "Empty positional input";
               positional := v :: !positional;
               collect remaining
         in
         collect rest;
         let common = {
           profile_path = !profile_path; network = !network;
           state_directory = !state_directory;
           witness_config_path = !witness_config_path;
           timeout_seconds = !timeout_seconds; json = !json;
           zkir_version = !zkir_version; ledger_version = !ledger_version;
           ir_major = !ir_major;
         } in
         let command = match name, List.rev !positional with
           | "check", [path] ->
               Check {path; scenarios_file = !scenarios_file;
                      copy_dirs = List.rev !copy_dirs; common}
           | "deploy", [bundle] -> Deploy {bundle; common}
           | "contract", address :: remaining ->
               let action = match !read, !describe, remaining, !arguments_file with
                 | true, false, [], None -> Read
                 | false, true, [], None -> Describe
                 | false, false, entrypoint :: arguments, arguments_file ->
                     if arguments_file <> None && arguments <> [] then
                       bad "Use positional arguments or --args, not both";
                     Call {entrypoint; arguments; arguments_file}
                 | _ -> bad "Select one entrypoint, --read, or --describe"
               in
               Contract {address; package = !package; action; common}
           | "transaction", [operation_id; "status"] ->
               Transaction {operation_id; resume = false; common}
           | "transaction", [operation_id; "resume"] ->
               Transaction {operation_id; resume = true; common}
           | _ -> bad "Missing or extra positional inputs; use --help"
         in
         Parsed command
       with Invalid message -> Error message | Show_help -> Help help)
  | _ -> Unhandled
