"""Atomic, exclusive publication of an already authenticated evidence bundle."""
import ctypes
from dataclasses import dataclass
import errno
import os
from pathlib import Path
import shutil
import stat
import sys
import tempfile

from schema import path as relative_path


@dataclass(frozen=True)
class EvidenceFile:
    data: bytes
    mode: str = "100644"


def rename_directory_exclusively(staging, destination):
    """One native atomic operation; never use check-then-os.rename as fallback.

    Darwin constants/signature: SDK sys/fcntl.h and sys/stdio.h.
    Linux constants/signature: renameat2(2), AT_FDCWD/RENAME_NOREPLACE.
    Both functions take (int, const char *, int, const char *, unsigned int).
    Unsupported kernels/filesystems propagate their native error without publish.
    """
    platform = {"darwin": ("renameatx_np", -2, 0x00000004),
                "linux": ("renameat2", -100, 1)}.get(sys.platform)
    if platform is None:
        raise OSError(errno.ENOTSUP, "exclusive directory publication is unsupported", str(destination))
    symbol, at_fdcwd, flags = platform
    library = ctypes.CDLL(None, use_errno=True)
    try:
        rename = getattr(library, symbol)
    except AttributeError as error:
        raise OSError(errno.ENOTSUP, f"{symbol} is unavailable", str(destination)) from error
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    ctypes.set_errno(0)
    result = rename(at_fdcwd, os.fsencode(staging), at_fdcwd, os.fsencode(destination), flags)
    if result != 0:
        saved_errno = ctypes.get_errno()
        raise OSError(saved_errno, os.strerror(saved_errno), str(destination))


def publish_bundle(destination, bundle):
    """Write, close and read back every file before making the final path exist."""
    destination = Path(destination)
    # Resolve the parent only: an existing final symlink, including a dangling
    # one, is an existing destination and must never redirect the publication.
    destination = destination.parent.resolve() / destination.name
    if os.path.lexists(destination):
        raise FileExistsError(errno.EEXIST, "evidence destination already exists", str(destination))
    if "receipt.json" not in bundle:
        raise ValueError("EVIDENCE_RECEIPT_REQUIRED")
    for name, file in bundle.items():
        relative_path(name)
        if type(file) is not EvidenceFile or type(file.data) is not bytes or file.mode not in ("100644", "100755"):
            raise ValueError("INVALID_EVIDENCE_FILE")
    destination.parent.mkdir(parents=True, exist_ok=True)
    staging = Path(tempfile.mkdtemp(prefix=f".{destination.name}.staging-", dir=destination.parent))
    try:
        for name, file in bundle.items():
            target = staging / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(file.data)
            target.chmod(0o755 if file.mode == "100755" else 0o644)
        actual = {str(file.relative_to(staging)) for file in staging.rglob("*") if not file.is_dir()}
        if actual != set(bundle):
            raise ValueError("EVIDENCE_INVENTORY_MISMATCH")
        for name, expected in bundle.items():
            target = staging / name
            if target.is_symlink() or not target.is_file() or target.read_bytes() != expected.data:
                raise ValueError("EVIDENCE_BYTES_MISMATCH")
            actual_mode = "100755" if target.stat().st_mode & stat.S_IXUSR else "100644"
            if actual_mode != expected.mode:
                raise ValueError("EVIDENCE_MODE_MISMATCH")
        # This call also refuses a destination created after the initial check.
        # No file writes or closes happen after publication.
        rename_directory_exclusively(staging, destination)
    finally:
        if staging.exists():
            shutil.rmtree(staging)
