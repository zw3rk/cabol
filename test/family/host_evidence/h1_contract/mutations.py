import copy
def mutate_fact(cert, mutation_id):
    out = copy.deepcopy(cert)
    field, value = mutation_id.split("=", 1); out[field] = value
    return out
def assert_one_fact_change(before, after, mutation_id):
    field = mutation_id.split("=", 1)[0]
    assert before != after and all(before[k] == after[k] for k in before if k != field)
