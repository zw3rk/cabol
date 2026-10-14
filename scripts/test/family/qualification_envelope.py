#!/usr/bin/env python3
"""Validate private, unaccepted qualification bundles without promoting them."""
import hashlib
import json
import os
from pathlib import Path
import re
import stat

import check_family_contract_coverage as law


class Rejected(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise Rejected(message)


def loads(raw):
    try:
        return law.loads_strict_json(raw, 'QUALIFICATION-ENVELOPE')
    except (ValueError, UnicodeError) as error:
        raise Rejected(str(error)) from error


def fields(value, expected, label):
    require(type(value) is dict and set(value) == set(expected), label + ': exact fields required')
    return value


def indexed(rows, key, label):
    require(type(rows) is list, label + ': array required')
    result = {}
    for row in rows:
        require(type(row) is dict and key in row, label + ': missing key')
        value = row[key]
        require(type(value) is str and value not in result, label + ': invalid or duplicate key')
        result[value] = row
    return result


def hex_sha(value):
    require(type(value) is str and re.fullmatch('[0-9a-f]{64}', value) is not None,
            'SHA-256 must be lowercase hexadecimal')
    return value


def read_regular(path, owned=True):
    """Read one non-symlink file; retain the descriptor identity through the read."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, 'rb') as stream:
            before = os.fstat(stream.fileno())
            require(stat.S_ISREG(before.st_mode) and before.st_nlink == 1
                    and (not owned or before.st_uid == os.geteuid()),
                    'regular unaliased payload required')
            data = stream.read()
            after = os.fstat(stream.fileno())
            current = os.stat(path, follow_symlinks=False)
            identity = lambda s: (s.st_dev, s.st_ino, s.st_mode, s.st_nlink,
                                  s.st_size, s.st_mtime_ns, s.st_ctime_ns)
            require(identity(before) == identity(after) == identity(current),
                    'payload identity or bytes changed while reading')
            return data
    except OSError as error:
        raise Rejected('payload read: ' + str(error)) from error


def payload(root, descriptor, key='file'):
    fields(descriptor, {key, 'bytes', 'sha256'}, 'payload descriptor')
    name = descriptor[key]
    require(type(name) is str and name not in ('', '.', '..')
            and Path(name).name == name and '\x00' not in name,
            'payload must be one relative leaf')
    require(type(descriptor['bytes']) is int and descriptor['bytes'] >= 0,
            'payload byte count must be a nonnegative integer')
    hex_sha(descriptor['sha256'])
    data = read_regular(Path(root)/name)
    require(len(data) == descriptor['bytes']
            and hashlib.sha256(data).hexdigest() == descriptor['sha256'],
            'payload byte count or hash mismatch: ' + name)
    return data


def validate_private_data(value):
    # Preserve the public grammar and duplicate-map-key checks. Python's bool
    # is an int subclass, so the private comparison boundary also checks tags.
    try:
        law.validate_data(value)
    except (ValueError, TypeError) as error:
        raise Rejected('invalid Data: ' + str(error)) from error
    def tags(data):
        if data[0] == 'c':
            require(type(data[1]) is int, 'Data constructor tag must be an integer')
            children = data[2]
        elif data[0] == 'l':
            children = data[1]
        elif data[0] == 'm':
            children = [item for pair in data[1] for item in pair]
        else:
            children = []
        for child in children:
            tags(child)
    tags(value)


def validate_compile_labels(compiled):
    require(compiled['effective_optimization'] in ['O0', 'O1', 'O2', 'O3'], 'unknown optimization label')
    require(compiled['residual_mode'] in [None, 'host-fold', 'residual', 'fixture-residual'],
            'unknown residual mode')
    require(type(compiled['outer_lambdas']) is int and compiled['outer_lambdas'] >= 0,
            'outer lambda count must be nonnegative')


def validate_reference_text(kind, text):
    # Eval_reference.string_of_result uses OCaml %S for string/error values.
    quoted = r'"(?:[^"\\\r\n]|\\(?:[\\"ntrb ]|[0-9]{3}|x[0-9a-fA-F]{2}))*"'
    other = r'(?:true|false|-?[0-9]+|<bytes>|<const>|<delay>|<builtin [^<>\r\n]+/[0-9]+>|' + quoted + ')'
    patterns = {'success-unit': r'Success\(unit\)', 'success-closure': r'Success\(<closure>\)',
                'success-other': r'Success\(' + other + r'\)',
                'failure': r'Failure\(' + quoted + r'\)', 'unsupported': r'Unsupported\(' + quoted + r'\)'}
    require(kind in patterns and re.fullmatch(patterns[kind], text) is not None,
            'reference kind/result text mismatch')


def shape(value, schema, label):
    """Closed recursive shapes; bool never satisfies an integer field."""
    if isinstance(schema, dict):
        fields(value, schema, label)
        for key, child in schema.items():
            shape(value[key], child, label + '/' + key)
    elif isinstance(schema, list):
        require(type(value) is list, label + ': array required')
        for child in value:
            shape(child, schema[0], label + '[]')
    elif isinstance(schema, tuple):
        if value is not None:
            shape(value, schema[0], label)
    elif schema in (str, int, bool):
        require(type(value) is schema, label + ': wrong scalar type')
    elif schema == 'sha':
        hex_sha(value)
    elif schema == 'data':
        validate_private_data(value)
    else:
        require(type(value) is type(schema) and value == schema, label + ': wrong literal')


DESCRIPTOR = {'file': str, 'bytes': int, 'sha256': 'sha'}
SPAN = {key: int for key in ['line_start', 'column_start', 'line_end', 'column_end']}
DIAGNOSTIC = {'schema': 'cabol.family.diagnostic/v1', 'code': str, 'span': SPAN}
L4_CORE = {'schema': 'cabol.family.l4-facts/v1', 'publication_input_root': 'sha',
           'reproducibility_root': 'sha', 'diagnostic': DIAGNOSTIC, 'route_enrolled': True}
TOOL = {'name': str, 'version': (str,), 'state': str}
SERIALIZATION = {'state': str, 'bytes': (DESCRIPTOR,), 'length': (int,),
                 'sha256': ('sha',), 'reason': (str,), 'tool': TOOL}
COST = {'state': str, 'cpu': (str,), 'memory': (str,), 'ledger_era': (str,),
        'cost_model_sha256': ('sha',), 'reason': (str,), 'tool': TOOL}
VECTOR = {'id': str, 'actual': bool, 'expected': str, 'input': DESCRIPTOR,
          'context': DESCRIPTOR, 'vector_sha256': 'sha', 'tool': {'name': str, 'version': (str,)},
          'r4_sha256': 'sha', 'cost': COST, 'raw_flat': SERIALIZATION,
          'validated_flat': SERIALIZATION, 'double_cbor': SERIALIZATION}
FILE_FACT = {'logical_path': str, 'payload': DESCRIPTOR}
GENERATION = {'label': str, 'generation_sha256': 'sha', 'artifact_group_sha256': 'sha',
              'publication_input_root': 'sha', 'source': FILE_FACT, 'invalid_source': FILE_FACT,
              'diagnostic': DIAGNOSTIC, 'pretty': FILE_FACT, 'compact': FILE_FACT,
              'map': FILE_FACT, 'fingerprint': FILE_FACT, 'blueprint': (FILE_FACT,),
              'publication_receipt': DESCRIPTOR, 'retained_vectors': [VECTOR]}
BINDING = {'id': str, 'path': str, 'role': str, 'sha256': 'sha'}
ROUTE = {'route': [str], 'source': BINDING, 'support_sources': [BINDING], 'review_key': [str],
         'profile': {'id': str, 'sha256': 'sha', 'purpose': str, 'operation': 'compile', 'payload': DESCRIPTOR},
         'l4_core': L4_CORE, 'generations': [GENERATION]}
PUBLICATION = {'directory': str, 'receipt_sha256': 'sha', 'content_sha256': 'sha',
               'validation': 'validated-against-pair-member', 'durability': str}
TYPED_PROVENANCE = {'route_profile_id': str, 'publication_provenance': 'exact_public_route_v1',
                    'generation_a': PUBLICATION, 'generation_b': PUBLICATION}
COMPILER_OBSERVATION = {'case': str, 'argv': [str], 'cwd': str, 'source_path': str,
                        'status': str, 'stdout': DESCRIPTOR, 'stderr': DESCRIPTOR,
                        'outputs': [{'path': str, 'sha256': ('sha',)}]}
PROCESS_GENERATION = {'label': str, 'jobs': int, 'generation': str, 'retained_directory': str,
                      'publication_directory': str, 'invocation_directories': [str],
                      'compiler_path': str, 'compiler_sha256_before': 'sha', 'compiler_sha256_after': 'sha',
                      'compiler_observations': [COMPILER_OBSERVATION],
                      'vector_observations': [{'id': str, 'input_sha256': 'sha', 'observation': DESCRIPTOR,
                                               'stdout': DESCRIPTOR, 'stderr': DESCRIPTOR}]}
EXECUTION = {'route_profile_id': str, 'publication_input_root': 'sha', 'reproducibility_root': 'sha',
             'A': PROCESS_GENERATION, 'B': PROCESS_GENERATION}
SIDECAR_DESCRIPTOR = {'path': str, 'bytes': int, 'sha256': 'sha'}
SIDECAR_COMPILE = {'source_path': str, 'language': str, 'policy': str, 'source': SIDECAR_DESCRIPTOR,
                   'policy_bytes': SIDECAR_DESCRIPTOR, 'pretty_uplc': SIDECAR_DESCRIPTOR,
                   'outer_lambdas': int, 'effective_optimization': str, 'residual_mode': (str,)}
REFERENCE = {'key': str, 'input': 'data', 'application': 'one Data argument via Eval_reference.evaluate_validator_with_data',
             'outcome_kind': str, 'outcome': str}
SOURCE_MANIFEST = {'schema': 'cabol.family.source-observations/1', 'status': 'UNACCEPTED',
                   'producer': {'path': str, 'sha256_before': 'sha', 'sha256_after': 'sha'},
                   'policy_preview': {'directory': str, 'manifest_sha256': 'sha'},
                   'generic_vectors': [{'id': str, 'input': 'data'}],
                   'evidence': SIDECAR_DESCRIPTOR,
                   'sources': [{'compile': SIDECAR_COMPILE, 'reference_observations': [REFERENCE]}]}
PREVIEW = {'schema': 'cabol.family.unaccepted-document-preview/1', 'status': 'UNACCEPTED',
           'files': [SIDECAR_DESCRIPTOR], 'r3_sha256': 'sha', 'observations_sha256': 'sha',
           'proposed_rows': [[str]]}
INPUTS = {'schema': 'cabol.family.qualification-inputs/1', 'compiler_source': {'commit': str, 'tree': str},
          'census': DESCRIPTOR, 'frozen_cases': DESCRIPTOR,
          'source_observations': {'manifest': DESCRIPTOR, 'payloads': [{'path': str, 'payload': DESCRIPTOR}]},
          'document_preview': {'frozen_manifest': DESCRIPTOR, 'manifest': DESCRIPTOR,
                               'payloads': [{'path': str, 'payload': DESCRIPTOR}]}}
PRODUCER = {'schema': 'cabol.family.qualification-producer/1', 'exporter': {'path': str, 'sha256': 'sha'},
            'compiler_closure': {'directory': str, 'commit': str, 'tree': str,
                                 'executables': [{'name': str, 'path': str, 'sha256': 'sha'}]},
            'source_observations_directory': str, 'document_preview_directory': str,
            'frozen_document_preview_directory': str}


def descriptors(value):
    if type(value) is dict:
        if set(value) == {'file', 'bytes', 'sha256'}:
            yield value
        else:
            for child in value.values():
                yield from descriptors(child)
    elif type(value) is list:
        for child in value:
            yield from descriptors(child)


def validate_publisher(value, candidate_sha, provenance_sha):
    shape(value, {'schema': 'cabol.family.qualification-publisher/1', 'status': 'UNACCEPTED',
                  'candidate_sha256': 'sha', 'provenance_sha256': 'sha', 'outcome': 'published',
                  'durability': {'state': str, 'reason': (str,)}}, 'publisher')
    require(value['candidate_sha256'] == candidate_sha and value['provenance_sha256'] == provenance_sha,
            'publisher belongs to different candidate bytes')
    durability = value['durability']
    require((durability['state'] == 'confirmed' and durability['reason'] is None) or
            (durability['state'] == 'uncertain' and bool(durability['reason'])), 'invalid publisher durability')
    return durability


def load_bundle(directory):
    root = Path(directory)
    require(root.is_absolute() and root == root.resolve(), 'canonical candidate directory required')
    info = root.stat()
    require(stat.S_ISDIR(info.st_mode) and info.st_uid == os.geteuid(), 'candidate directory owner')
    raw = {name: read_regular(root/name) for name in ['candidate.json', 'provenance.json', 'completion.json']}
    candidate, provenance, completion = (loads(raw[name]) for name in raw)
    shape(candidate, {'schema': 'cabol.family.qualification-candidate/1', 'status': 'UNACCEPTED',
                       'inputs': INPUTS, 'routes': [ROUTE]}, 'candidate')
    shape(provenance, {'schema': 'cabol.family.qualification-provenance/1', 'status': 'UNSIGNED-UNACCEPTED',
                        'candidate_sha256': 'sha', 'producer': PRODUCER,
                        'routes': [{'typed_publication': TYPED_PROVENANCE, 'execution': EXECUTION}]}, 'provenance')
    shape(completion, {'schema': 'cabol.family.qualification-completion/1', 'status': 'UNACCEPTED',
                       'publication_durability': 'not-asserted; consume publisher outcome',
                       'files': [DESCRIPTOR]}, 'completion')
    require(provenance['candidate_sha256'] == hashlib.sha256(raw['candidate.json']).hexdigest(),
            'candidate/provenance hash mismatch')
    inventory = indexed(completion['files'], 'file', 'completion inventory')
    require(list(inventory) == sorted(inventory), 'completion inventory order')
    require(set(inventory) | {'completion.json'} == {p.name for p in root.iterdir()}
            and 'completion.json' not in inventory, 'incomplete or extra candidate files')
    blobs = {name: payload(root, desc) for name, desc in inventory.items()}
    referenced = {'candidate.json', 'provenance.json'}
    for desc in descriptors([candidate, provenance]):
        require(desc['file'] in inventory and desc == inventory[desc['file']], 'unbound payload descriptor')
        referenced.add(desc['file'])
    require(referenced == set(inventory), 'unreferenced candidate payload')
    publisher_path = root.with_name(root.name + '.publisher.json')
    publisher = loads(read_regular(publisher_path))
    durability = validate_publisher(publisher, hashlib.sha256(raw['candidate.json']).hexdigest(),
                                    hashlib.sha256(raw['provenance.json']).hexdigest())
    return candidate, provenance, blobs, durability


def mapped_payloads(blobs, rows, label):
    mapping = indexed(rows, 'path', label)
    require(list(mapping) == sorted(mapping), label + ': order')
    require(len({row['payload']['file'] for row in rows}) == len(rows), label + ': copied payload alias')
    out = {}
    for path, row in mapping.items():
        fields(row, {'path', 'payload'}, label)
        require(path and not Path(path).is_absolute() and '..' not in Path(path).parts
                and Path(path).as_posix() == path, label + ': relative path')
        out[path] = blobs[row['payload']['file']]
    return out


def mapped_descriptor(mapping, descriptor):
    shape(descriptor, SIDECAR_DESCRIPTOR, 'copied descriptor')
    require(descriptor['path'] in mapping, 'missing copied descriptor path')
    data = mapping[descriptor['path']]
    require(type(descriptor['bytes']) is int and descriptor['bytes'] == len(data)
            and descriptor['sha256'] == hashlib.sha256(data).hexdigest(), 'copied descriptor bytes changed')
    return data


def domain_digest(domain, data):
    return hashlib.sha256(domain.encode() + b'\x1f' + data).hexdigest()


MACHINE_RESULT = {'id': str, 'observed': bool, 'artifact_digest': 'sha'}
MACHINE = {'policy': str, 'language': str, 'variant': str, 'source_path': str, 'source_bytes': ['sha'],
           'source_root': 'sha', 'policy_root': 'sha', 'vector_root': 'sha', 'semantic_root': 'sha',
           'parser_located': bool, 'parser_probe': str, 'checker_located': bool, 'checker_probe': str,
           'artifact_digest': 'sha', 'artifact_bytes': int, 'adapter_root': 'sha',
           'results': [MACHINE_RESULT],
           'semantic_results': [dict(MACHINE_RESULT, input_sha256='sha')],
           'abi_results': [dict(MACHINE_RESULT, input_sha256='sha')]}


def original_manifest(directory, copied):
    require(Path(directory).is_absolute(), 'absolute original input directory required')
    require(read_regular(Path(directory)/'UNACCEPTED.json') == copied,
            'input manifest differs from original live-owner capture')


def generic_vector_table(source_manifest):
    require('generic_vectors' in source_manifest, 'missing actual emitter generic input table; historical sidecar incomplete')
    rows = source_manifest['generic_vectors']
    shape(rows, [{'id': str, 'input': 'data'}], 'generic vector table')
    table = indexed(rows, 'id', 'generic vector table')
    require(list(table) == law.CELL_VECTORS, 'exact ordered generic vector table required')
    return {key: row['input'] for key, row in table.items()}


def validate_source_observations(source_manifest, evidence, mapping, census, frozen):
    # The full entry point validates the final policy/producer envelope first.
    # This component can also audit retained preliminary same-call observations.
    shape(source_manifest['sources'], SOURCE_MANIFEST['sources'], 'source observations')
    shape(evidence, {'schema': 'cabol.family.cell_evidence/1', 'generator': 'test/family/emit_cell_evidence.ml',
                     'vector_root': 'sha', 'vector_ids': [str],
                     'checker_probes': {name: str for name in ['PasCard', 'AdaBasic', 'CardaLog', 'Karda']},
                     'implementations': [MACHINE]}, 'machine evidence')
    require(evidence['vector_ids'] == law.CELL_VECTORS, 'generic vector inventory')
    require(evidence['vector_root'] == domain_digest('cabol.family.vectors',
            '\n'.join(law.CELL_VECTORS).encode()), 'generic vector root mismatch')
    authority = law.validate_frozen_cases(frozen, 'ENVELOPE-FROZEN')
    machine = indexed(evidence['implementations'], 'source_path', 'machine sources')
    source_rows = census['source_rows']
    suffixes = {'.pascard': 'PasCard', '.abas': 'AdaBasic', '.clog': 'CardaLog', '.karda': 'Karda'}
    expected = {r[1]: r for r in source_rows if r[1].startswith('examples/family/contracts/')
                and Path(r[1]).suffix in suffixes}
    sidecars = {}
    for row in source_manifest['sources']:
        path = row['compile']['source_path']
        require(path not in sidecars, 'duplicate same-compile source')
        sidecars[path] = row
    require(set(machine) == set(sidecars) == set(expected) and len(machine) == 53,
            'exact source53 inventories required')
    used = {source_manifest['evidence']['path']}
    generic_inputs = generic_vector_table(source_manifest)
    for path, observed in machine.items():
        compiled = sidecars[path]['compile']
        validate_compile_labels(compiled)
        require(compiled['policy'] == observed['policy'] == expected[path][5]
                and compiled['language'] == observed['language'] == suffixes[Path(path).suffix]
                and observed['variant'] == Path(path).stem, 'source identity mismatch: ' + path)
        source, policy, pretty = (mapped_descriptor(mapping, compiled[key])
                                  for key in ['source', 'policy_bytes', 'pretty_uplc'])
        used.update(compiled[key]['path'] for key in ['source', 'policy_bytes', 'pretty_uplc'])
        require(source == read_regular(law.ROOT/path), 'source bytes differ from reviewed tree: ' + path)
        require(observed['source_root'] == domain_digest('cabol.family.source', source)
                and observed['source_bytes'] == [observed['source_root']], 'source domain root mismatch')
        require(observed['policy_root'] == domain_digest('cabol.family.policy', policy), 'whole SPEC root mismatch')
        artifact = domain_digest('cabol.family.artifact', pretty)
        require(observed['artifact_digest'] == artifact and observed['artifact_bytes'] == len(pretty),
                'same-compile artifact mismatch')
        require(observed['adapter_root'] == domain_digest('cabol.family.adapter',
                (observed['language'] + '|' + Path(path).suffix).encode()), 'adapter root mismatch')
        require(observed['semantic_root'] == authority['semantic_root']
                and observed['vector_root'] == evidence['vector_root'], 'vector/semantic root mismatch')
        references = indexed(sidecars[path]['reference_observations'], 'key', 'reference observations')
        keys = set()
        for group, column in [('generic', 'results'), ('semantic', 'semantic_results'), ('abi', 'abi_results')]:
            results = indexed(observed[column], 'id', 'machine ' + group)
            if group == 'generic':
                require(set(results) == set(law.CELL_VECTORS), 'generic cases missing')
            else:
                variant = law.semantic_variant_for(observed['policy'], observed['variant'])
                required = law.required_semantic_ids(observed['policy'], variant) if group == 'semantic' else \
                    law.required_abi_ids(law.abi_variant_for_stem(observed['policy'], observed['variant'], variant))
                law.validate_execution_rows(observed[column], required, authority['by_id'], 'ENVELOPE-' + group)
            for case, result in results.items():
                key = group + '/' + case
                keys.add(key)
                require(key in references, 'same-call reference missing: ' + key)
                reference = references[key]
                validate_reference_text(reference['outcome_kind'], reference['outcome'])
                require(result['observed'] == (reference['outcome_kind'] == 'success-unit')
                        and result['artifact_digest'] == artifact, 'reference outcome/artifact mismatch')
                if reference['outcome_kind'] == 'success-unit':
                    require(reference['outcome'] == 'Success(unit)', 'unit result text mismatch')
                if group == 'generic':
                    require(reference['input'] == generic_inputs[case],
                            'generic reference input differs from actual emitter vector table')
                else:
                    require(reference['input'] == authority['by_id'][case]['input'], 'frozen reference input mismatch')
        require(keys == set(references), 'extra reference observations')
    require(used == set(mapping), 'unreferenced source observation payload')
    return machine, sidecars


def validate_previews(inputs, blobs, source_manifest, evidence, census):
    import qualification_preview as preview
    documents = inputs['document_preview']
    frozen_raw = blobs[documents['frozen_manifest']['file']]
    bound_raw = blobs[documents['manifest']['file']]
    frozen, bound = loads(frozen_raw), loads(bound_raw)
    shape(frozen, PREVIEW, 'frozen preview')
    shape(bound, PREVIEW, 'bound preview')
    require({k: v for k, v in frozen.items() if k != 'observations_sha256'} ==
            {k: v for k, v in bound.items() if k != 'observations_sha256'}, 'frozen document bytes changed')
    require(source_manifest['policy_preview']['manifest_sha256'] == hashlib.sha256(frozen_raw).hexdigest(),
            'source run did not bind frozen preview')
    require(bound['observations_sha256'] == hashlib.sha256(preview.canonical(evidence).encode()).hexdigest(),
            'bound preview does not bind final machine evidence')
    mapping = mapped_payloads(blobs, documents['payloads'], 'document payloads')
    listed = indexed(bound['files'], 'path', 'preview files')
    require(len(listed) == 22 and list(listed) == sorted(listed) and set(listed) == set(mapping),
            'exact22 frozen document payloads required')
    for row in listed.values():
        mapped_descriptor(mapping, row)
    rendered = preview.render(census, bound['proposed_rows'], evidence)
    require(rendered['r3_sha256'] == bound['r3_sha256'], 'R3 source changed')
    require({name: text.encode() for name, text in rendered['files'].items()} == mapping,
            'candidate declarations/documents differ from pure derived preview')
    return mapping, frozen, bound


def validate_compiler_source(inputs, producer, source_manifest, expected_commit, expected_tree):
    for value in [expected_commit, expected_tree]:
        require(re.fullmatch('[0-9a-f]{40}', value) is not None, 'explicit Git commit/tree required')
    require(inputs['compiler_source'] == {'commit': expected_commit, 'tree': expected_tree}, 'unexpected source closure')
    closure = producer['compiler_closure']
    require(closure['commit'] == expected_commit and closure['tree'] == expected_tree, 'producer source closure mismatch')
    root = Path(closure['directory'])
    require(root.is_absolute() and root.is_dir(), 'absolute existing archive closure required')
    executables = indexed(closure['executables'], 'name', 'compiler executables')
    require(list(executables) == ['adabasic', 'cardalog', 'karda', 'pascard'], 'four exact compiler executables required')
    marker = read_regular(root/'.cabol-d123-closure').decode().splitlines()
    require(len(marker) == 5 and marker[0] == expected_tree
            and set(marker[1:]) == {name + ' ' + row['sha256'] for name, row in executables.items()},
            'archive-owned compiler marker mismatch')
    for name, entry in executables.items():
        path = root/'_build/install/default/bin'/name
        require(Path(entry['path']) == path, 'compiler path outside exact closure')
        require(hashlib.sha256(read_regular(path.resolve(), owned=False)).hexdigest() == entry['sha256'],
                'installed compiler binary changed')
    emitter = source_manifest['producer']
    require(Path(emitter['path']).resolve() == (root/'_build/default/test/family/emit_cell_evidence.exe').resolve(),
            'source emitter is outside the compiler archive')
    emitter_sha = hashlib.sha256(read_regular(Path(emitter['path']).resolve(), owned=False)).hexdigest()
    require(emitter['sha256_before'] == emitter['sha256_after'] == emitter_sha, 'source emitter changed')
    exporter = producer['exporter']
    require(Path(exporter['path']).is_absolute() and hashlib.sha256(read_regular(
        Path(exporter['path']).resolve(), owned=False)).hexdigest() == exporter['sha256'], 'exporter binary changed')
    return executables


def validate_evaluator_result(status, stdout, actual, stderr):
    # Stricter private qualification: the selected V3 validator must return
    # Unit itself. An unevaluated lambda can contain the same Unit substring.
    # Public R3/R4 facts remain unchanged; ambiguous observations stay unaccepted.
    if actual:
        require(status == 'exit:0' and stdout.strip() == b'(program 1.1.0 (con unit ()))',
                'selected validator did not return the complete Unit result')
    else:
        # pluc exits 6 for an evaluation error (pluc USAGE.md, "Exit Codes":
        # 2 parse, 3 timeout, 4 resource, 5 I/O, 6 evaluation, 7 internal,
        # 1 usage). The retained historical evidence was produced by the
        # pre-2026-10-14 pluc, which exited 1 for every failure; exit 1 stays
        # accepted so that sealed records still validate. Neither status is
        # enough alone: the empty stdout and an evaluation diagnostic are
        # required, so no other failure class is relabeled as a rejection.
        require(status in ('exit:1', 'exit:6') and not stdout,
                'process outcome does not demonstrate validator rejection')
        # These are the actual retained PluC evaluation/type diagnostics.
        # Unknown exit-1/6 diagnostics require investigation, never relabeling.
        diagnostic = stderr.strip()
        require(diagnostic.startswith((b'Evaluation error: ', b'Type mismatch: '))
                or re.match(rb'[^\r\n]+:[0-9]+:[0-9]+: Evaluation error: ', diagnostic) is not None,
                'exit-1/6 diagnostic does not establish an evaluation rejection')


def compiler_identity(actual, expected, sha):
    try:
        require(Path(actual).is_absolute() and Path(expected).is_absolute()
                and os.path.samefile(actual, expected), 'route compiler file identity mismatch')
    except OSError as error:
        raise Rejected('compiler identity: ' + str(error)) from error
    require(hashlib.sha256(read_regular(Path(actual).resolve(), owned=False)).hexdigest() == sha,
            'route compiler bytes changed')


def profile_parts(raw, sha):
    prefix = b'cabol.family.route-profile/v2\0'
    require(len(raw) <= 65536 and raw.startswith(prefix)
            and hashlib.sha256(raw).hexdigest() == sha, 'profile payload byte binding')
    offset = len(prefix)
    parts = []
    while offset < len(raw):
        pair = []
        for _ in range(2):
            require(offset + 8 <= len(raw), 'truncated profile length')
            length = int.from_bytes(raw[offset:offset+8], 'big')
            offset += 8
            require(offset + length <= len(raw), 'truncated profile value')
            try:
                pair.append(raw[offset:offset+length].decode('utf-8'))
            except UnicodeError as error:
                raise Rejected('invalid profile text') from error
            offset += length
        parts.append(tuple(pair))
    return parts


def profile_invocation(parts, compiler, source):
    # Interpret the exact public profile transcript; never guess flags by lane.
    slots = {}
    for index, (key, value) in enumerate(parts):
        if key != 'slot.id':
            continue
        block = parts[index+1:index+5]
        require(len(block) == 4 and [k for k, _ in block[:3]] ==
                ['slot.direction', 'slot.path-policy', 'slot.cardinality']
                and block[2][1] == '1' and value not in slots, 'profile slot shape')
        direction, policy = block[0][1], block[1][1]
        leaf_key, leaf = block[3]
        if direction == 'input:case-source':
            require(policy == 'case-source-path' and (leaf_key, leaf) == ('slot.output-leaf:none', ''),
                    'profile source slot policy')
            slots[value] = (source, None)
        else:
            require(direction.startswith('output:artifact:') and policy == 'private-route-output-leaf-cwd'
                    and leaf_key == 'slot.output-leaf:some' and leaf not in ['', '.', '..']
                    and Path(leaf).name == leaf, 'profile output slot policy')
            slots[value] = (leaf, direction.removeprefix('output:'))
    argv = []
    used = set()
    for key, value in parts:
        if key == 'template.fixed':
            argv.append(value)
        elif key == 'template.slot':
            require(value in slots, 'profile template references unknown slot')
            used.add(value)
            argv.append(slots[value][0])
    require(argv and used == set(slots), 'incomplete profile template')
    argv[0] = compiler
    outputs = {leaf: role for leaf, role in slots.values() if role is not None}
    require(len(outputs) == sum(role is not None for _, role in slots.values()), 'duplicate profile output leaf')
    return argv, outputs


D3_ROUTE = {key: str for key in ['case_class', 'route_id', 'case_id', 'route_profile_id',
                               'status', 'disposition', 'stdout_path', 'stderr_path']}
D3_ROUTE.update({key: 'sha' for key in ['route_profile_sha256', 'source_sha256', 'stdout_sha256', 'stderr_sha256']})
D3_VECTOR = {'id': str, 'purpose': str, 'route_profile_id': str, 'input_sha256': 'sha', 'context_sha256': 'sha',
             'expected': str, 'actual': str, 'tool': TOOL, 'vector_sha256': 'sha', 'r4_sha256': 'sha', 'cost': COST,
             'serializations': [dict({k: v for k, v in SERIALIZATION.items() if k != 'bytes'}, role=str)]}
D3_RECEIPT = {'schema': 'cabol.family.publication-d3/v1',
              'identity': {**{k: str for k in ['language_id', 'language_version', 'route_profile_id', 'cell_id',
                                              'purpose', 'operation']},
                           'specialization_id': (str,), 'route_profile_sha256': 'sha'},
              **{k: 'sha' for k in ['generation_sha256', 'artifact_group_sha256', 'retained_set_sha256',
                                    'fact_root', 'content_sha256']},
              'source_logical_path': str, 'invalid_source_logical_path': str,
              'invalid_diagnostic': dict(SPAN, code=str), 'routes': [D3_ROUTE], 'vectors': [D3_VECTOR],
              'files': [{'path': str, 'role': str, 'length': int, 'sha256': 'sha'}]}


def validate_artifact_path(logical_path, role, files):
    require([fact['path'] for fact in files if fact['role'] == role] == [logical_path],
            'R2 artifact logical path differs from its original D3 role: ' + role)


def publication_files(directory, raw, receipt):
    # These are the live owner's original D3 bytes, already validated against
    # its accepted pair member. This inspector is not an authenticity service
    # for arbitrarily rewritten originals.
    root = Path(directory)
    require(root.is_absolute() and root.is_dir(), 'missing original D3 publication')
    require(read_regular(root/'receipt.json') == raw, 'receipt differs from original D3 publication')
    shape(receipt, D3_RECEIPT, 'D3 receipt')
    files = indexed(receipt['files'], 'path', 'D3 files')
    require(list(files) == sorted(files), 'D3 file inventory order')
    result = {}
    roles = set()
    for name, fact in files.items():
        relative = Path(name)
        require(not relative.is_absolute() and relative.parts and all(p not in ['', '.', '..'] for p in relative.parts)
                and str(relative) == name, 'D3 file path')
        require(fact['role'] not in roles, 'duplicate D3 file role')
        roles.add(fact['role'])
        data = read_regular(root/relative)
        require(fact['length'] >= 0 and len(data) == fact['length']
                and hashlib.sha256(data).hexdigest() == fact['sha256'], 'D3 file bytes mismatch')
        result[fact['role']] = data
    require({str(p.relative_to(root)) for p in root.rglob('*') if not p.is_dir()} == set(files) | {'receipt.json'},
            'D3 complete file inventory mismatch')
    return result


def validate_route(row, provenance, binding, all_bindings, machine, sidecar, blobs, executable):
    key = tuple(row['route'])
    require(len(key) == 3 and key[:2] == (machine['policy'], machine['language'])
            and row['profile']['id'] == '.'.join([key[1].lower(), key[0].lower(), key[2], 'compile']),
            'route identity differs from source or compile profile')
    require(row['source'] == {'id': binding['source_id'], 'path': binding['path'], 'role': binding['role'],
                              'sha256': hashlib.sha256(read_regular(law.ROOT/binding['path'])).hexdigest()},
            'selected route source binding mismatch')
    require(row['review_key'] == list(binding['review_key']), 'source review key mismatch')
    expected_support = [{'id': b['source_id'], 'path': b['path'], 'role': b['role'],
                         'sha256': hashlib.sha256(read_regular(law.ROOT/b['path'])).hexdigest()}
                        for b in all_bindings if b['source_id'] != binding['source_id']]
    require(row['support_sources'] == expected_support, 'support source inventory mismatch')
    typed, execution = provenance['typed_publication'], provenance['execution']
    require(typed['route_profile_id'] == execution['route_profile_id'] == row['profile']['id'], 'route/profile provenance mismatch')
    for name in ['publication_input_root', 'reproducibility_root']:
        require(execution[name] == row['l4_core'][name], 'typed/execution root mismatch')
    generations = indexed(row['generations'], 'label', 'route generations')
    require(list(generations) == ['A', 'B'], 'exact A/B generations required')
    require(generations['A']['publication_input_root'] == row['l4_core']['publication_input_root'], 'first root mismatch')
    # Recheck the R5 artifact and vector semantics across A/B without comparing
    # generation-specific roots or payload filenames. Original D3 ownership is
    # checked separately below; these exact bytes must also agree with each other.
    a, b = generations['A'], generations['B']
    require(a['generation_sha256'] != b['generation_sha256'], 'R5 generations must be distinct')
    for field in ['source', 'invalid_source', 'pretty', 'compact', 'map', 'fingerprint', 'blueprint']:
        left, right = a[field], b[field]
        require((left is None) == (right is None), 'R5 optional artifact mismatch')
        if left is not None:
            require(left['logical_path'] == right['logical_path']
                    and blobs[left['payload']['file']] == blobs[right['payload']['file']],
                    'R5 A/B artifact mismatch: ' + field)
    require(a['diagnostic'] == b['diagnostic'], 'R5 A/B diagnostic mismatch')
    def vector_semantics(vector):
        # Descriptor names identify copies, not the semantic R3/R4 payload.
        def bytes_only(value):
            if type(value) is dict:
                if set(value) == {'file', 'bytes', 'sha256'}:
                    return blobs[value['file']]
                return {k: bytes_only(v) for k, v in value.items()}
            if type(value) is list:
                return [bytes_only(v) for v in value]
            return value
        return bytes_only({k: v for k, v in vector.items() if k not in ['vector_sha256', 'r4_sha256']})
    av, bv = (indexed(g['retained_vectors'], 'id', 'R5 vectors') for g in [a, b])
    require(set(av) == set(bv) and all(vector_semantics(av[key]) == vector_semantics(bv[key]) for key in av),
            'R5 A/B vector semantics mismatch')
    for name in ['retained_directory', 'publication_directory']:
        require(execution['A'][name] != execution['B'][name], 'reused A/B execution directory')
    require(set(execution['A']['invocation_directories']).isdisjoint(execution['B']['invocation_directories']),
            'reused A/B compiler invocation')
    profile = profile_parts(blobs[row['profile']['payload']['file']], row['profile']['sha256'])
    pretty = sidecar['pretty_bytes']
    for label, generation in generations.items():
        process = execution[label]
        publication = typed['generation_' + label.lower()]
        require(process['label'] == label and process['publication_directory'] == publication['directory'],
                'publication/execution association mismatch')
        require(publication['durability'] in ['durable', 'parent-sync-uncertain'], 'invalid D3 durability')
        compiler_identity(process['compiler_path'], executable['path'], executable['sha256'])
        require(process['compiler_sha256_before'] ==
                process['compiler_sha256_after'] == executable['sha256'], 'route compiler identity mismatch')
        require(1 <= process['jobs'] <= 8 and len(set(process['invocation_directories'])) == 2
                and len(process['invocation_directories']) == 2, 'compiler invocation ownership')
        require(hashlib.sha256(process['generation'].encode()).hexdigest() == generation['generation_sha256'],
                'generation exact bytes mismatch')
        retained = Path(process['retained_directory'])
        require(retained.is_absolute() and retained.is_dir(), 'missing original retained execution')
        source_bytes = blobs[generation['source']['payload']['file']]
        require(source_bytes == read_regular(law.ROOT/binding['path']), 'R2 source mismatch')
        require(blobs[generation['pretty']['payload']['file']] == pretty, 'machine/R2 pretty bytes mismatch')
        require(generation['diagnostic'] == row['l4_core']['diagnostic'], 'generation diagnostic mismatch')
        require(hashlib.sha256(blobs[generation['publication_receipt']['file']]).hexdigest() ==
                publication['receipt_sha256'], 'D3 receipt bytes mismatch')
        receipt_raw = blobs[generation['publication_receipt']['file']]
        receipt = loads(receipt_raw)
        original_files = publication_files(publication['directory'], receipt_raw, receipt)
        for field, role in [('source', 'source:valid'), ('invalid_source', 'source:invalid'),
                            ('pretty', 'artifact:uplc'), ('compact', 'artifact:compact-uplc'),
                            ('map', 'artifact:source-map'), ('fingerprint', 'artifact:fingerprint'),
                            ('blueprint', 'artifact:blueprint')]:
            fact = generation[field]
            require((fact is None) == (role not in original_files), 'D3 artifact availability mismatch')
            if fact is not None:
                require(blobs[fact['payload']['file']] == original_files[role], 'R2/D3 payload mismatch: ' + field)
                if role.startswith('artifact:'):
                    validate_artifact_path(fact['logical_path'], role, receipt['files'])
        require(generation['source']['logical_path'] == receipt['source_logical_path'].replace(':', '/')
                and generation['invalid_source']['logical_path'] == receipt['invalid_source_logical_path'].replace(':', '/'),
                'R2/D3 source logical path mismatch')
        require(receipt['invalid_diagnostic'] == dict(generation['diagnostic']['span'],
                code=generation['diagnostic']['code']), 'D3 diagnostic mismatch')
        for field, value in receipt['identity'].items():
            if field == 'route_profile_sha256':
                continue
            tag = 'identity.' + field
            if field == 'specialization_id':
                tag += ':none' if value is None else ':some'
                value = '' if value is None else value
            require([(k, v) for k, v in profile if k == tag] == [(tag, value)], 'profile transcript identity mismatch')
        require(receipt['schema'] == 'cabol.family.publication-d3/v1'
                and receipt['fact_root'] == generation['publication_input_root']
                and receipt['generation_sha256'] == generation['generation_sha256']
                and receipt['artifact_group_sha256'] == generation['artifact_group_sha256']
                and receipt['content_sha256'] == publication['content_sha256'], 'D3 accepted member mismatch')
        require(receipt['identity']['route_profile_id'] == row['profile']['id']
                and receipt['identity']['route_profile_sha256'] == row['profile']['sha256']
                and receipt['identity']['language_id'] == key[1].lower()
                and receipt['identity']['cell_id'] == key[0].lower()
                and receipt['identity']['purpose'] == row['profile']['purpose']
                and receipt['identity']['operation'] == 'compile', 'D3 profile mismatch')
        compiler_rows = indexed(process['compiler_observations'], 'case', 'compiler observations')
        require(set(compiler_rows) == {'positive', 'invalid'}, 'positive/invalid compiler cases required')
        require({item['cwd'] for item in compiler_rows.values()} == set(process['invocation_directories']),
                'compiler observation directory association')
        receipt_routes = indexed(receipt['routes'], 'case_class', 'D3 compiler cases')
        require(set(receipt_routes) == set(compiler_rows), 'D3/compiler case inventory')
        retained_compilers = {}
        for number in ['0', '1']:
            directory = retained/number
            raw_compiler = loads(read_regular(directory/'observation.json'))
            shape(raw_compiler, {'route': str, 'cwd': str, 'argv': [str], 'status': str,
                                 'outputs': [{'path': str, 'retained_file': (str,)}]}, 'original compiler observation')
            require(raw_compiler['route'] not in retained_compilers, 'duplicate retained compiler route')
            retained_compilers[raw_compiler['route']] = (directory, raw_compiler)
        require(set(retained_compilers) == {fact['route_id'] for fact in receipt_routes.values()},
                'original compiler route inventory')
        for case, observation in compiler_rows.items():
            original_directory, original = retained_compilers[receipt_routes[case]['route_id']]
            require(all(observation[field] == original[field] for field in ['cwd', 'argv', 'status']),
                    'compiler invocation differs from original generation capture')
            require([output['path'] for output in observation['outputs']] ==
                    [output['path'] for output in original['outputs']], 'original compiler output inventory mismatch')
            owned_files = {'observation.json', 'stdout', 'stderr'}
            for current, captured in zip(observation['outputs'], original['outputs']):
                leaf = captured['retained_file']
                if leaf is None:
                    require(current['sha256'] is None, 'missing original compiler output')
                else:
                    require(leaf not in ['', '.', '..'] and Path(leaf).name == leaf and leaf not in owned_files,
                            'original compiler retained output leaf')
                    owned_files.add(leaf)
                    require(hashlib.sha256(read_regular(original_directory/leaf)).hexdigest() == current['sha256'],
                            'original compiler output bytes mismatch')
            require({p.name for p in original_directory.iterdir()} == owned_files,
                    'original compiler file inventory mismatch')
            for stream in ['stdout', 'stderr']:
                require(read_regular(original_directory/stream) == blobs[observation[stream]['file']],
                        'compiler stream differs from original generation capture')
            require(Path(observation['cwd']).is_absolute() and observation['argv']
                    and observation['argv'][0] == process['compiler_path'], 'compiler argv/working directory')
            require(observation['status'] == ('exit:0' if case == 'positive' else 'exit:2'),
                    'compiler terminal status')
            fact = receipt_routes[case]
            logical = receipt['source_logical_path' if case == 'positive' else 'invalid_source_logical_path']
            source_parts = logical.split(':')
            require(len(source_parts) == 2 and Path(observation['source_path']).is_absolute()
                    and Path(observation['source_path']).parts[-2:] == tuple(source_parts), 'compiler source path association')
            require(Path(observation['cwd']).name == fact['route_id'], 'compiler route directory association')
            expected_argv, output_roles = profile_invocation(profile, process['compiler_path'], observation['source_path'])
            require(observation['argv'] == expected_argv, 'complete compiler argv differs from profile')
            expected_outputs = [{'path': str(Path(observation['cwd'])/leaf),
                                 'sha256': hashlib.sha256(original_files[role]).hexdigest() if case == 'positive' else None}
                                for leaf, role in output_roles.items()]
            require(observation['outputs'] == expected_outputs, 'complete compiler output inventory mismatch')
            source_role = 'source:valid' if case == 'positive' else 'source:invalid'
            require(fact['source_sha256'] == hashlib.sha256(original_files[source_role]).hexdigest()
                    and fact['status'] == ('exited:0' if case == 'positive' else 'exited:2')
                    and fact['disposition'] == ('success' if case == 'positive' else 'evidence-error'),
                    'compiler receipt source/status mismatch')
            require(fact['route_profile_id'] == row['profile']['id'] and fact['route_profile_sha256'] == row['profile']['sha256'],
                    'compiler receipt profile mismatch')
            for stream in ['stdout', 'stderr']:
                require(blobs[observation[stream]['file']] == original_files['command:' + case + ':' + stream],
                        'compiler stream differs from original publication')
                require(hashlib.sha256(blobs[observation[stream]['file']]).hexdigest() == fact[stream + '_sha256'],
                        'compiler stream differs from accepted D3 receipt')
            if case == 'invalid':
                require(loads(blobs[observation['stderr']['file']]) == generation['diagnostic'],
                        'compiler diagnostic bytes mismatch')
                require(not blobs[observation['stdout']['file']] and
                        all(output['sha256'] is None for output in observation['outputs']), 'invalid compiler output residue')
            else:
                expected_outputs = [generation[name]['payload']['sha256'] for name in ['pretty', 'compact', 'map', 'fingerprint']]
                if generation['blueprint'] is not None:
                    expected_outputs.append(generation['blueprint']['payload']['sha256'])
                require(sorted(output['sha256'] for output in observation['outputs'] if output['sha256'] is not None) ==
                        sorted(expected_outputs), 'compiler artifact observations differ from R2')
            for output in observation['outputs']:
                require(Path(output['path']).parent == Path(observation['cwd']), 'compiler output ownership')
        receipt_vectors = indexed(receipt['vectors'], 'id', 'D3 vectors')
        vectors = indexed(generation['retained_vectors'], 'id', 'retained vectors')
        observed = indexed(process['vector_observations'], 'id', 'vector processes')
        expected_cases = {r['id']: r for r in machine['semantic_results'] + machine['abi_results']}
        require(set(vectors) == set(observed) == set(expected_cases) == set(receipt_vectors),
                'route retained vector inventory mismatch')
        for vector_id, vector in vectors.items():
            fact = receipt_vectors[vector_id]
            require(fact['purpose'] == row['profile']['purpose'] and fact['route_profile_id'] == row['profile']['id']
                    and fact['tool'] == dict(vector['tool'], state='supported'), 'D3 vector identity/tool mismatch')
            require(vector['actual'] == expected_cases[vector_id]['observed']
                    and vector['expected'] in ['accept', 'reject'], 'machine/retained outcome mismatch')
            require(vector['actual'] == (vector['expected'] == 'accept'), 'retained expected/actual mismatch')
            require(fact['expected'] == vector['expected'] and fact['actual'] ==
                    ('accept' if vector['actual'] else 'reject') and fact['vector_sha256'] == vector['vector_sha256']
                    and fact['r4_sha256'] == vector['r4_sha256'] and fact['cost'] == vector['cost'], 'D3/R4 fact mismatch')
            for kind in ['input', 'context']:
                require(fact[kind + '_sha256'] == hashlib.sha256(blobs[vector[kind]['file']]).hexdigest(),
                        'D3 exact vector bytes mismatch')
            authority = law.frozen_authority()['by_id'][vector_id]
            require(vector['actual'] == (authority['expected'] == 'success-unit'), 'retained outcome violates frozen expectation')
            vector_input = loads(blobs[vector['input']['file']])
            validate_private_data(vector_input)
            require(vector_input == authority['input'], 'retained frozen input mismatch')
            serializations = indexed(fact['serializations'], 'role', 'D3 serialization roles')
            require(set(serializations) == {'raw-flat', 'validated-flat', 'double-cbor'}, 'serialization role inventory')
            for field in ['raw_flat', 'validated_flat', 'double_cbor']:
                serialization = vector[field]
                role = field.replace('_', '-')
                require({k: v for k, v in serialization.items() if k != 'bytes'} ==
                        {k: v for k, v in serializations[role].items() if k != 'role'}, 'serialization observation changed')
                if serialization['state'] == 'observed':
                    require(serialization['bytes'] is not None and serialization['reason'] is None,
                            'observed serialization missing bytes')
                    raw = blobs[serialization['bytes']['file']]
                    require(serialization['length'] == len(raw) and serialization['sha256'] ==
                            hashlib.sha256(raw).hexdigest(), 'serialization byte identity mismatch')
                else:
                    require(serialization['state'] == 'unavailable' and serialization['bytes'] is None
                            and serialization['length'] is None and serialization['sha256'] is None
                            and bool(serialization['reason']), 'unavailable serialization changed')
            require(observed[vector_id]['input_sha256'] == hashlib.sha256(pretty).hexdigest(), 'retained executable bytes mismatch')
            vector_directory = retained/vector_id
            require(Path(vector_id).name == vector_id and vector_id not in ['', '.', '..']
                    and vector_directory.is_dir() and {p.name for p in vector_directory.iterdir()} ==
                    {'input.uplc', 'observation.json', 'stdout', 'stderr'}, 'original retained vector inventory')
            require(read_regular(vector_directory/'input.uplc') == pretty, 'original retained compiler artifact mismatch')
            for stream, filename in [('observation', 'observation.json'), ('stdout', 'stdout'), ('stderr', 'stderr')]:
                require(blobs[observed[vector_id][stream]['file']] == read_regular(vector_directory/filename),
                        'evaluator bytes differ from original generation capture: ' + stream)
            observation = loads(blobs[observed[vector_id]['observation']['file']])
            shape(observation, {'cwd': str, 'argv': [str], 'status': str, 'message': (str,), 'wall_seconds': int,
                                'retained_input': str, 'program_sha256_before': 'sha', 'program_sha256_after': 'sha'},
                  'evaluator observation')
            validate_evaluator_result(observation['status'],
                                      blobs[observed[vector_id]['stdout']['file']], vector['actual'],
                                      blobs[observed[vector_id]['stderr']['file']])
            require(observation['message'] is None and observation['wall_seconds'] == 20
                    and observation['retained_input'] == 'input.uplc', 'evaluator invocation metadata')
            argv = observation['argv']
            require(len(argv) == 6 and argv[1:4] == ['--timeout', '15', '--arg']
                    and argv[4].encode() == blobs[vector['context']['file']], 'retained evaluator argv/context mismatch')
            require(observation['program_sha256_before'] == observation['program_sha256_after'] ==
                    hashlib.sha256(read_regular(Path(argv[0]).resolve(), owned=False)).hexdigest(), 'evaluator binary changed')


def validate(directory, expected_commit, expected_tree):
    candidate, provenance, blobs, durability = load_bundle(directory)
    inputs = candidate['inputs']
    census = loads(blobs[inputs['census']['file']])
    require(census == law.load_manifest(), 'execution census differs from reviewed tree')
    selected = law.publication_source_bindings(census)
    bindings = law.implementation_bindings(census)
    source_inputs = inputs['source_observations']
    source_manifest = loads(blobs[source_inputs['manifest']['file']])
    shape(source_manifest, SOURCE_MANIFEST, 'source observations')
    mapping = mapped_payloads(blobs, source_inputs['payloads'], 'source payloads')
    evidence = loads(mapped_descriptor(mapping, source_manifest['evidence']))
    frozen = loads(blobs[inputs['frozen_cases']['file']])
    require(blobs[inputs['frozen_cases']['file']] == law.FROZEN_CASES.read_bytes(),
            'frozen authority bytes differ')
    machine, sidecars = validate_source_observations(source_manifest, evidence, mapping, census, frozen)
    documents, frozen_preview, bound_preview = validate_previews(inputs, blobs, source_manifest, evidence, census)
    producer = provenance['producer']
    for directory, descriptor in [
            ('source_observations_directory', source_inputs['manifest']),
            ('document_preview_directory', inputs['document_preview']['manifest']),
            ('frozen_document_preview_directory', inputs['document_preview']['frozen_manifest'])]:
        original_manifest(producer[directory], blobs[descriptor['file']])
    require(source_manifest['policy_preview']['directory'] == producer['frozen_document_preview_directory'],
            'frozen preview directory mismatch')
    binaries = validate_compiler_source(inputs, producer, source_manifest, expected_commit, expected_tree)
    for path, sidecar in sidecars.items():
        policy_path = '/'.join(Path(path).parts[:4]) + '/SPEC.md'
        require(policy_path in documents and mapped_descriptor(mapping, sidecar['compile']['policy_bytes']) ==
                documents[policy_path], 'source policy bytes differ from frozen SPEC')
    rows = candidate['routes']
    keys = [tuple(row['route']) for row in rows]
    require(len(keys) == 40 and keys == sorted(set(keys)) and set(keys) == set(selected), 'exact sorted40 routes required')
    bound_paths = {b['path'] for group in bindings.values() for b in group}
    require(len(bound_paths) == 52 and bound_paths <= set(machine), 'bound52 source paths missing')
    process_rows = {}
    for row in provenance['routes']:
        profile = row['typed_publication']['route_profile_id']
        require(profile not in process_rows, 'duplicate route provenance')
        process_rows[profile] = row
    require(set(process_rows) == {row['profile']['id'] for row in rows}, 'route provenance inventory mismatch')
    for row in rows:
        key = tuple(row['route'])
        source = machine[selected[key]['path']]
        require(source['parser_located'] and source['checker_located'], 'selected source lacks located diagnostics')
        expectations = law.CELL_EXPECTATIONS[(key[0], source['variant'])]
        require(all(item['observed'] == expectations[item['id']] for item in source['results']),
                'selected generic semantic mismatch')
        sidecar = dict(sidecars[selected[key]['path']])
        sidecar['pretty_bytes'] = mapped_descriptor(mapping, sidecar['compile']['pretty_uplc'])
        validate_route(row, process_rows[row['profile']['id']], selected[key], bindings[key],
                       source, sidecar, blobs, binaries[key[1].lower()])
        references = indexed(sidecar['reference_observations'], 'key', 'selected reference observations')
        for group, column in [('semantic', 'semantic_results'), ('abi', 'abi_results')]:
            for result in source[column]:
                require(references[group + '/' + result['id']]['outcome_kind'] ==
                        ('success-unit' if result['observed'] else 'failure'),
                        'selected reference closure/unsupported is not validator acceptance or rejection')
    proposals = []
    for row in rows:
        source = machine[row['source']['path']]
        roots = {name: source[name] for name in ['source_root', 'policy_root', 'vector_root', 'adapter_root',
                                                'artifact_digest', 'semantic_root']}
        roots['semantic_execution_root'] = law.execution_results_root('cabol.family.semantic-execution', source['semantic_results'])
        roots['abi_execution_root'] = law.execution_results_root('cabol.family.abi-execution', source['abi_results'])
        proposals.append({'route': row['route'], 'review_key': row['review_key'], 'source_path': row['source']['path'],
                          'roots_for_independent_review': roots, 'public_l4_core': row['l4_core']})
    return {'schema': 'cabol.family.unaccepted-envelope-validation/1', 'status': 'UNACCEPTED',
            'candidate_sha256': provenance['candidate_sha256'], 'publisher_durability': durability,
            'confirmed': durability['state'] == 'confirmed',
            'compiler_source': inputs['compiler_source'], 'source_records': len(machine),
            'implementation_bound_paths': len(bound_paths), 'selected_routes': len(rows),
            'unselected_sources': sorted(set(machine) - {binding['path'] for binding in selected.values()}),
            'unbound_sources': sorted(set(machine) - bound_paths),
            'route_proposals': proposals,
            'acceptance': 'none; exact artifacts and all40 current-root independent reviews still required'}


def main():
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--candidate', required=True, type=Path)
    parser.add_argument('--expected-commit', required=True)
    parser.add_argument('--expected-tree', required=True)
    args = parser.parse_args()
    try:
        result = validate(args.candidate, args.expected_commit, args.expected_tree)
    except (Rejected, ValueError, KeyError, TypeError, OSError) as error:
        parser.exit(1, 'private qualification envelope: REJECTED: ' + str(error) + '\n')
    print(json.dumps(result, sort_keys=True, indent=2, allow_nan=False))
    return 0 if result['confirmed'] else 2


if __name__ == '__main__':
    raise SystemExit(main())
