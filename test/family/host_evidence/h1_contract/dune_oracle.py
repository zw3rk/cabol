"""Independent finite Dune certificate predicate."""
def check_dune(authority, observations, cert, selection):
    if cert["source"] != selection["source"]: raise AssertionError("WRONG_UNIT_OWNER")
    for field, code in (("wrapper", "WRONG_WRAPPER_VIEW"), ("private_module", "WRONG_PRIVATE_VISIBILITY"),
                        ("interface_exports", "WRONG_INTERFACE_EXPORT"), ("copy", "WRONG_COPY_ORIGIN"),
                        ("generated", "WRONG_GENERATED_RECIPE"), ("flags", "WRONG_EFFECTIVE_FLAGS"),
                        ("installed_command", "WRONG_COMMAND_ARGV")):
        if cert[field] != selection[field]: raise AssertionError(code)
    return True
