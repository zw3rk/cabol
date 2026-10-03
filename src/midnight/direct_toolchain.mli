(** Direct ZKIR configuration and bounded tools. No Compact compiler or external
    serializer is invoked. Profile parsing is offline and does not start tools. *)
type error = { code : string; detail : string }
type runtime = { node_major : int; compact_runtime : string; compact_js : string;
                 midnight_js : string; wallet_facade : string; proof_server : string }
type profile = private { name : string; network_id : string; ir_minor : int;
                         zkir_version : string; tool_path : string option; tool_sha256 : string option;
                         serializer_revision : string; runtime : runtime; tool_seconds : int }
type overrides = { tool_path : string option; tool_sha256 : string option;
                   serializer_revision : string option; ir_minor : int option }
type installed_tools = { zkir_path : string; zkir_sha256 : string }
type resolved = private { profile : profile; executable : string; sha256 : string }
type tool_identity = { path : string; version : string; sha256 : string }
type status = Exited of int | Signaled of int | Timed_out | Output_limit
            | Interrupted of int
type output_identity = { bytes : int; sha256 : string }
type process_result = { status : status; stdout : output_identity;
                        stderr : output_identity; elapsed_seconds : float; diagnostic : string }
val serializer_revision : string
val empty_overrides : overrides
val profile_of_json : Yojson.Safe.t -> (profile, error) result
(** Enforces the frozen v1 preprod/devnet compatibility set. Mainnet and
    unsupported IR/runtime combinations fail closed. Unknown fields are ignored,
    duplicate JSON fields are rejected. No credential values enter this record. *)

val resolve : ?cli:overrides -> ?environment:overrides ->
  ?installed:installed_tools -> profile -> (resolved, error) result
(** Field precedence: CLI, profile, environment, installed defaults. An explicit
    empty/invalid value is an error. Paths must be absolute; no PATH search. *)

val environment_overrides : unit -> (overrides, error) result
(** Reads product variables CABOL_MIDNIGHT_ZKIR, _ZKIR_SHA256,
    _SERIALIZER_REVISION, _IR_MINOR. Invalid explicit values are not ignored. *)

val installed_tools_of_json : Yojson.Safe.t -> (installed_tools, error) result
(** Reads the Nix-installed tools.json identity. *)

val file_sha256 : string -> (string, error) result
val validate_tool : resolved -> (tool_identity, error) result
(** Hashes before executing --version; requires exact upstream version output. *)

val run : ?on_diagnostic:(string -> unit) -> ?stdin:string ->
  ?environment:string array -> timeout_seconds:float ->
  executable:string -> args:string list -> unit -> (process_result, error) result
(** Executes argv directly in a new session with bounded stdin (empty by default). Terminates owned
    process group at timeout, interruption, excess output, and completion; reaps
    its child. Output is capped at 1 MiB per stream and returned only as hashes
    and lengths. Progress callbacks receive safe byte counts, never raw tool
    output, argv, paths, or inherited secrets. Synchronous: do not use concurrent
    calls while another thread changes process signal handlers. *)

val run_capture : ?on_diagnostic:(string -> unit) -> ?stdin:string ->
  ?environment:string array -> timeout_seconds:float -> executable:string ->
  args:string list -> unit -> (process_result * string, error) result
(** Same bounds and cleanup as [run], but returns raw stdout for a private JSON
    bridge. Never log this transport string without protocol validation/redaction.
    Raw stderr is never returned. Input cap: 16 MiB; each output cap: 1 MiB. *)

val run_zkir : ?on_diagnostic:(string -> unit) -> resolved -> args:string list ->
  unit -> (process_result, error) result
(** Revalidates tool identity immediately before each bounded operation. *)
