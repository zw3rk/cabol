#!/usr/bin/env python3
"""Validate private, unaccepted qualification bundles without promoting them."""
import hashlib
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


def read_regular(path):
    """Read one non-symlink file; retain the descriptor identity through the read."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, 'rb') as stream:
            before = os.fstat(stream.fileno())
            require(stat.S_ISREG(before.st_mode) and before.st_nlink == 1,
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
