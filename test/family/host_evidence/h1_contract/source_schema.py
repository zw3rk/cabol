"""Explicit source variants admitted by the Stage 2 contract profile.

Dune derivations and contexts beyond the accepted Stage 1 types remain absent.
This module contains shape checks only, with no source/lookup truth.
"""
from schema import (boolean, digest, edges, enum, fields, integer, path, sequence,
                    span, string, variant)


CONSTRUCTORS = (
    "implementation", "interface", "value_binding", "function_param", "case", "binding_op",
    "attribute", "type_declaration", "constructor_declaration", "label_declaration", "extension_constructor",
    "module_binding", "module_declaration", "module_type_declaration", "value_description",
    "open_declaration", "open_description", "include_declaration", "include_description",
    "functor_unit", "functor_named", "class_declaration", "class_type_declaration",
    "Pstr_eval", "Pstr_value", "Pstr_primitive", "Pstr_type", "Pstr_typext", "Pstr_exception",
    "Pstr_module", "Pstr_recmodule", "Pstr_modtype", "Pstr_open", "Pstr_class", "Pstr_class_type",
    "Pstr_include", "Pstr_attribute", "Pstr_extension",
    "Psig_value", "Psig_type", "Psig_typesubst", "Psig_typext", "Psig_exception", "Psig_module",
    "Psig_modsubst", "Psig_recmodule", "Psig_modtype", "Psig_modtypesubst", "Psig_open", "Psig_include",
    "Psig_class", "Psig_class_type", "Psig_attribute", "Psig_extension",
    "Ppat_any", "Ppat_var", "Ppat_alias", "Ppat_constant", "Ppat_interval", "Ppat_tuple", "Ppat_construct",
    "Ppat_variant", "Ppat_record", "Ppat_array", "Ppat_or", "Ppat_constraint", "Ppat_type", "Ppat_lazy",
    "Ppat_unpack", "Ppat_exception", "Ppat_effect", "Ppat_extension", "Ppat_open",
    "Pexp_ident", "Pexp_constant", "Pexp_let", "Pexp_function", "Pexp_apply", "Pexp_match", "Pexp_try",
    "Pexp_tuple", "Pexp_construct", "Pexp_variant", "Pexp_record", "Pexp_field", "Pexp_setfield",
    "Pexp_array", "Pexp_ifthenelse", "Pexp_sequence", "Pexp_while", "Pexp_for", "Pexp_constraint",
    "Pexp_coerce", "Pexp_send", "Pexp_new", "Pexp_setinstvar", "Pexp_override", "Pexp_letmodule",
    "Pexp_letexception", "Pexp_assert", "Pexp_lazy", "Pexp_poly", "Pexp_object", "Pexp_newtype",
    "Pexp_pack", "Pexp_open", "Pexp_letop", "Pexp_extension", "Pexp_unreachable",
    "Ptyp_any", "Ptyp_var", "Ptyp_arrow", "Ptyp_tuple", "Ptyp_constr", "Ptyp_object", "Ptyp_class",
    "Ptyp_alias", "Ptyp_variant", "Ptyp_poly", "Ptyp_package", "Ptyp_open", "Ptyp_extension",
    "Pmod_ident", "Pmod_structure", "Pmod_functor", "Pmod_apply", "Pmod_apply_unit", "Pmod_constraint",
    "Pmod_unpack", "Pmod_extension", "Pmty_ident", "Pmty_signature", "Pmty_functor", "Pmty_with",
    "Pmty_typeof", "Pmty_extension", "Pmty_alias", "Pwith_type", "Pwith_typesubst", "Pwith_module",
    "Pwith_modsubst", "Pwith_modtype", "Pwith_modtypesubst",
    "Pcl_constr", "Pcl_structure", "Pcl_fun", "Pcl_apply", "Pcl_let", "Pcl_constraint", "Pcl_extension",
    "Pcl_open", "Pcf_inherit", "Pcf_val", "Pcf_method", "Pcf_constraint", "Pcf_initializer",
    "Pcf_attribute", "Pcf_extension", "Pcty_constr", "Pcty_signature", "Pcty_arrow", "Pcty_extension",
    "Pcty_open", "Pctf_inherit", "Pctf_val", "Pctf_method", "Pctf_constraint", "Pctf_attribute", "Pctf_extension",
)


def longident(value):
    variant(Lident={"name": string}, Ldot={"prefix": longident, "name": string},
            Lapply={"functor": longident, "argument": longident})(value)


def source_specs(existing, ref, namespaces):
    """Extend only source records; all edges remain category-checked."""
    from predefined import schema_variants
    predefined_origin, predefined_type, predefined_proof = schema_variants(ref)

    def target(ident):
        try:
            ref("declarations")(ident)
        except ValueError:
            ref("exposures")(ident)

    def group(value):
        if type(value) is str:
            ref("binding_groups")(value)
        else:
            variant(NoSourceGroup={})(value)

    def minus_one(value):
        if type(value) is not int or value != -1:
            raise ValueError("UNLOCATED_COMPILER_POSITION_REQUIRED")

    def true(value):
        if value is not True:
            raise ValueError("UNLOCATED_COMPILER_GHOST_REQUIRED")

    from compiler_identity import identity_schema
    descriptor = fields(compiler_identity=identity_schema, namespace=enum(*namespaces), name=string,
        location=variant(CompilerReported={"source_name": string, "span": span},
            CompilerUnlocated={"source_name": enum("_none_"),
                               "span": fields(start_byte=minus_one, end_byte=minus_one, ghost=true)}),
        installed_source=variant(NotAssociated={},
            SourceAnchor={"path": edges, "constructor": enum("value_description", "module_declaration", "module_type_declaration",
                             "type_declaration", "extension_constructor", "class_description", "class_type_declaration"),
                          "span": span, "name_span": span}))
    file_identity = fields(path=string, sha256=digest, bytes=integer, mode=enum("100644", "100755"))
    node = ref("nodes")
    existing["nodes"]["constructor"] = enum(*CONSTRUCTORS)
    existing["declarations"].update(
        origin=variant(source={"owner": node, "names": sequence(fields(owner=node, field_path=edges,
                                                                        span=span, decoded_name=string), True)},
                       imported_signature={"import_id": ref("imports"), "signature_path": edges, "descriptor": descriptor},
                       compiler_predefined=predefined_origin),
        binding_group=group,
        role=enum("let", "parameter", "case", "loop", "letop", "module", "module_type", "signature",
                  "type", "constructor", "record_label", "class", "class_type", "instance_variable", "method",
                  "self", "inheritance_alias", "existential", "imported"),
        declared_type=variant(Int={}, Unannotated={}, Annotation={"node": node},
                              Primitive={"type_node": node, "primitives": sequence(string)},
                              ImportedDescriptor={"import_id": ref("imports"), "signature_path": edges},
                              CompilerPredefinedDescriptor=predefined_type))
    existing["scopes"]["kind"] = enum("compilation_unit", "let", "function", "case", "loop", "module",
                                              "signature", "class", "functor", "parameter_default", "pattern")
    existing["events"]["action"] = variant(
        Enter={"scope_id": ref("scopes")}, BindGroup={"group_id": ref("binding_groups")},
        OpenView={"view_id": ref("views")}, IncludeView={"view_id": ref("views")}, Exit={"scope_id": ref("scopes")})
    existing["references"].update(longident=longident, result=variant(
        Bound={"target": target, "proof": sequence(variant(
            LexicalBinding={"event_id": ref("events"), "declaration_id": ref("declarations")},
            OpenMember={"event_id": ref("events"), "view_id": ref("views"), "exposure_id": ref("exposures")},
            OpenMiss={"event_id": ref("events"), "view_id": ref("views"), "namespace": enum(*namespaces), "name": string},
            ModuleMember={"module_target": target, "view_id": ref("views"), "exposure_id": ref("exposures")},
            FollowAlias={"exposure_id": ref("exposures"), "captured_target": target},
            FollowInclude={"exposure_id": ref("exposures"), "target": target},
            RestrictSignature={"exposure_id": ref("exposures"), "signature_declaration": ref("declarations")},
            FunctorExport={"exposure_id": ref("exposures"), "application_node": node},
            CompilationImport={"context_id": ref("contexts"), "import_id": ref("imports"), "descriptor_path": edges},
            CompilerPredefined=predefined_proof))},
        Absent={"searched_environment": ref("environments"),
                "searched_view": variant(Lexical={}, View={"view_id": ref("views")}),
                "namespace": enum(*namespaces), "missing_component": string, "closed_evidence": sequence(node, True)},
        NeedsContext={"obligation": ref("obligations")}))
    existing["imports"] = dict(source_module_name=string, compiled_unit_name=string, compiler_interface_digest=lambda v: digest(v, 32),
                               source_interface=file_identity, compiled_interface=file_identity,
                               toolchain_id=digest, descriptor_digest=digest)
    existing["views"] = dict(owner=variant(SourceNode={"node": node},
        ImportedDescriptor={"import_id": ref("imports"), "signature_path": edges}),
        namespace_members=sequence(ref("exposures"), True))
    existing["exposures"] = None  # tagged records, checked explicitly by schema.py
    existing["applications"] = dict(occurrence=node, callee=node,
        arguments=sequence(fields(position=integer, label=variant(Nolabel={}, Labelled={"name": string}, Optional={"name": string}),
                                  expression=node)), execution=enum("executable", "metadata"),
        result=variant(KnownExpression={"expression": node},
            NeedsValue={"expression": node, "references": sequence(ref("references"), True),
                        "reason": enum("parameter", "conditional", "projection", "object_receiver", "first_class_module", "functor_result")},
            NeedsContext={"obligation": ref("obligations")},
            AnalysisBlocker={"occurrence": node, "feature": enum("unexpanded_extension")},
            Metadata={}))
    existing["obligations"] = dict(occurrence=node,
        kind=enum("NeedsValue", "NeedsContext", "AnalysisBlocker"),
        reason=enum("parameter", "conditional", "projection", "object_receiver", "first_class_module", "functor_result",
                    "missing_import", "unexpanded_extension"),
        references=sequence(ref("references"), True))
    existing["export_queries"] = dict(view=ref("views"), namespace=enum(*namespaces), name=string,
        result=variant(Exported={"exposure_id": ref("exposures")},
                       Hidden={"closed_evidence": sequence(node, True)}))
    return existing


def exposure_spec(ref):
    target = lambda value: variant(Declaration={"declaration_id": ref("declarations")},
                                  Exposure={"exposure_id": ref("exposures")})(value)
    return variant(
        Direct={"id": digest, "declaration": ref("declarations")},
        Alias={"id": digest, "alias_declaration": ref("declarations"), "captured_target": target},
        Included={"id": digest, "include_node": ref("nodes"), "target": target},
        Constrained={"id": digest, "constraint_node": ref("nodes"), "signature_declaration": ref("declarations"),
                     "implementation": variant(KnownDeclaration={"declaration": ref("declarations")}, UnknownImplementation={})},
        Functor={"id": digest, "application_node": ref("nodes"), "result_signature_declaration": ref("declarations"),
                 "substitution": sequence(fields(formal=ref("declarations"), actual=ref("declarations")), True)})
