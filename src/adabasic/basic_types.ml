(** AdaBasic Basic_types — surface TYPE/ENUM stubs mapped toward kernel.

    Prototype only (PARALLEL-FE A2). No parser. Maps teaching surface names
    onto [Cabol_kernel.Types] where a host quantity exists, plus a local
    nominal ENUM tag table. Used by [Basic_ir] Dim typing checks. *)

open Cabol_kernel

(** Surface type name as a teaching dialect would spell it. *)
type surface =
  | Int
  | Bool
  | Enum of string
      (** Named enum type; tags registered separately. *)

(** Host kind after mapping — what Dim/init may carry. *)
type host_kind =
  | KInt
      (** Z-backed scalar; maps toward [Types.Lovelace] / token amounts. *)
  | KBool
  | KEnum_tag of string
      (** Concrete enum tag string under a declared enum type. *)

type enum_decl = {
  name : string;
  tags : string list;
}

type type_table = {
  enums : enum_decl list;
}

let empty_table : type_table = { enums = [] }

let declare_enum (tt : type_table) ~(name : string) ~(tags : string list) :
    (type_table, string) result =
  if String.trim name = "" then Error "Basic_types: empty enum name"
  else if tags = [] then Error "Basic_types: enum must have at least one tag"
  else if List.exists (fun e -> String.equal e.name name) tt.enums then
    Error (Printf.sprintf "Basic_types: enum %S already declared" name)
  else Ok { enums = { name; tags } :: tt.enums }

let lookup_enum (tt : type_table) (name : string) : enum_decl option =
  List.find_opt (fun e -> String.equal e.name name) tt.enums

(** Map surface type name to host kind (INT/BOOL fixed; ENUM needs table). *)
let map_surface (tt : type_table) (s : surface) : (host_kind, string) result =
  match s with
  | Int -> Ok KInt
  | Bool -> Ok KBool
  | Enum name -> (
      match lookup_enum tt name with
      | None ->
          Error (Printf.sprintf "Basic_types: unknown enum type %S" name)
      | Some _ ->
          (* Kind is "any tag of this enum"; concrete tag checked at init. *)
          Ok (KEnum_tag name))

(** INT maps to a Z quantity via [Types.Lovelace] constructor (teaching
    stand-in for Z-backed scalars). Not on-chain encoding. *)
let int_to_kernel_lovelace (n : int) : Types.Lovelace.t =
  Types.Lovelace.of_z (Z.of_int n)

let lovelace_to_int (l : Types.Lovelace.t) : int =
  Z.to_int (Types.Lovelace.to_z l)

(** Does [tag] belong to enum [enum_name] in [tt]? *)
let enum_tag_ok (tt : type_table) ~(enum_name : string) ~(tag : string) : bool =
  match lookup_enum tt enum_name with
  | None -> false
  | Some e -> List.exists (String.equal tag) e.tags

(** Check that a folded literal init matches a Dim surface type. *)
let check_init (tt : type_table) ~(surface : surface) ~(init_kind : host_kind)
    : (unit, string) result =
  match (surface, init_kind) with
  | Int, KInt -> Ok ()
  | Bool, KBool -> Ok ()
  | Enum ename, KEnum_tag tag ->
      if enum_tag_ok tt ~enum_name:ename ~tag then Ok ()
      else
        Error
          (Printf.sprintf
             "Basic_types: tag %S is not a member of enum %S" tag ename)
  | Int, _ -> Error "Basic_types: INT Dim requires integer init"
  | Bool, _ -> Error "Basic_types: BOOL Dim requires boolean init"
  | Enum ename, _ ->
      Error
        (Printf.sprintf "Basic_types: enum %S Dim requires enum tag init" ename)

(** Fixture table: [Status = { Pending, Ok, Failed }]. *)
let fixture_status_enum () : type_table =
  match
    declare_enum empty_table ~name:"Status" ~tags:[ "Pending"; "Ok"; "Failed" ]
  with
  | Ok tt -> tt
  | Error m -> failwith ("Basic_types fixture: " ^ m)
