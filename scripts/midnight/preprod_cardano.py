#!/usr/bin/env python3
"""Prepare current official Cardano Preprod inputs and pinned service metadata.

This module downloads only the small public environment JSON files and inspects
OCI registry manifests. It never pulls or starts containers and never creates
database credentials. The returned compose-shaped data is for a separate
orchestrator to consume.
"""

from __future__ import annotations

import hashlib
import json
import os
import platform
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


PREPROD_BASE = "https://book.world.dev.cardano.org/environments/preprod"
CONFIG_FILES = (
    "config.json",
    "topology.json",
    "byron-genesis.json",
    "shelley-genesis.json",
    "alonzo-genesis.json",
    "conway-genesis.json",
    "db-sync-config.json",
    "peer-snapshot.json",
)
CARDANO_NODE_TAG = "11.1.3"
DB_SYNC_TAG = "13.7.2.1"
POSTGRES_TAG = "17-alpine"
POSTGRES_INITDB_ARGS = "--auth-host=scram-sha-256"
MAX_RESPONSE_BYTES = 8 * 1024 * 1024
TIMEOUT_SECONDS = 10
POSTGRES_DATA_DIRECTORY = "/var/lib/postgresql/data/pgdata"


class PreparationError(RuntimeError):
    """Raised when source inputs cannot be verified safely."""


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def _request(url: str, *, headers: dict[str, str] | None = None) -> tuple[bytes, dict[str, str]]:
    request = urllib.request.Request(url, headers=headers or {})
    try:
        with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
            data = response.read(MAX_RESPONSE_BYTES + 1)
            if len(data) > MAX_RESPONSE_BYTES:
                raise PreparationError("public response exceeded the configured size limit")
            return data, {key.lower(): value for key, value in response.headers.items()}
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        raise PreparationError(f"unable to fetch public source: {urllib.parse.urlsplit(url).hostname}") from exc


def _write_public_input(directory: Path, filename: str) -> tuple[Path, str, dict[str, Any], str]:
    url = f"{PREPROD_BASE}/{filename}"
    destination = directory / filename
    provenance_path = directory / f"{filename}.source.json"

    if destination.exists() or provenance_path.exists():
        if not destination.is_file() or not provenance_path.is_file():
            raise PreparationError(f"incomplete existing public input: {filename}")
        try:
            provenance = json.loads(provenance_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise PreparationError(f"invalid provenance for existing public input: {filename}") from exc
        actual_hash = hashlib.sha256(destination.read_bytes()).hexdigest()
        if (
            provenance.get("sourceUrl") != url
            or provenance.get("sha256") != actual_hash
            or not isinstance(provenance.get("fetchedAtUtc"), str)
        ):
            raise PreparationError(f"existing public input changed or has mismatched provenance: {filename}")
        data = destination.read_bytes()
    else:
        data, _ = _request(url, headers={"Accept": "application/json"})
        try:
            parsed = json.loads(data)
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            raise PreparationError(f"official source is not valid JSON: {filename}") from exc
        if not isinstance(parsed, dict):
            raise PreparationError(f"official JSON root is not an object: {filename}")
        checksum = hashlib.sha256(data).hexdigest()
        metadata = {
            "sourceUrl": url,
            "sha256": checksum,
            "fetchedAtUtc": _utc_now(),
        }
        _atomic_create(destination, data)
        _atomic_create(provenance_path, (json.dumps(metadata, indent=2) + "\n").encode())
        provenance = metadata

    try:
        parsed = json.loads(data)
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise PreparationError(f"cached official input is not valid JSON: {filename}") from exc
    if not isinstance(parsed, dict):
        raise PreparationError(f"cached official JSON root is not an object: {filename}")
    fetched_at = provenance.get("fetchedAtUtc")
    if not isinstance(fetched_at, str):
        raise PreparationError(f"missing fetch time in provenance for {filename}")
    return destination, hashlib.sha256(data).hexdigest(), parsed, fetched_at


def _atomic_create(path: Path, data: bytes) -> None:
    """Create a file once; refuse to replace any pre-existing content."""
    temporary = path.with_name(f".{path.name}.tmp-{os.getpid()}")
    created_temporary = False
    try:
        descriptor = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        created_temporary = True
        with os.fdopen(descriptor, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        try:
            os.link(temporary, path)
        except FileExistsError as exc:
            raise PreparationError(f"refusing to overwrite existing path: {path.name}") from exc
    except FileExistsError as exc:
        raise PreparationError(f"temporary preparation path already exists: {temporary.name}") from exc
    finally:
        if created_temporary:
            try:
                temporary.unlink()
            except FileNotFoundError:
                pass


def _registry_token(host: str, repository: str) -> str:
    if host == "ghcr.io":
        query = urllib.parse.urlencode({"scope": f"repository:{repository}:pull"})
        raw, _ = _request(f"https://ghcr.io/token?{query}", headers={"Accept": "application/json"})
    elif host == "registry-1.docker.io":
        query = urllib.parse.urlencode(
            {"service": "registry.docker.io", "scope": f"repository:{repository}:pull"}
        )
        raw, _ = _request(f"https://auth.docker.io/token?{query}", headers={"Accept": "application/json"})
    else:
        raise PreparationError("unsupported public image registry")
    try:
        value = json.loads(raw)
        token = value.get("token") or value.get("access_token")
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise PreparationError("public image registry returned invalid token metadata") from exc
    if not isinstance(token, str) or not token:
        raise PreparationError("public image registry did not return a pull token")
    return token


def _image_reference(host: str, repository: str, tag: str) -> tuple[str, list[str]]:
    token = _registry_token(host, repository)
    base = f"https://{host}/v2/{repository}"
    accept = ", ".join(
        (
            "application/vnd.oci.image.index.v1+json",
            "application/vnd.docker.distribution.manifest.list.v2+json",
            "application/vnd.oci.image.manifest.v1+json",
            "application/vnd.docker.distribution.manifest.v2+json",
        )
    )
    manifest_data, manifest_headers = _request(
        f"{base}/manifests/{tag}", headers={"Authorization": f"Bearer {token}", "Accept": accept}
    )
    try:
        manifest = json.loads(manifest_data)
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise PreparationError(f"invalid manifest metadata for {repository}:{tag}") from exc
    digest = manifest_headers.get("docker-content-digest")
    if not isinstance(digest, str) or not digest.startswith("sha256:") or len(digest) != 71:
        raise PreparationError(f"registry did not provide a valid manifest digest for {repository}:{tag}")

    platforms: list[str] = []
    if isinstance(manifest.get("manifests"), list):
        for item in manifest["manifests"]:
            platform_data = item.get("platform", {})
            os_name, architecture = platform_data.get("os"), platform_data.get("architecture")
            if os_name and architecture and os_name != "unknown" and architecture != "unknown":
                platforms.append(f"{os_name}/{architecture}")
    else:
        descriptor = manifest.get("config", {}).get("digest")
        if not isinstance(descriptor, str):
            raise PreparationError(f"manifest has no platform descriptor for {repository}:{tag}")
        config_data, _ = _request(
            f"{base}/blobs/{descriptor}", headers={"Authorization": f"Bearer {token}"}
        )
        try:
            config = json.loads(config_data)
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            raise PreparationError(f"invalid image config for {repository}:{tag}") from exc
        platforms.append(f"{config.get('os', '?')}/{config.get('architecture', '?')}")
    if not platforms:
        raise PreparationError(f"manifest has no runnable platform for {repository}:{tag}")
    return f"{host}/{repository}@{digest}", sorted(set(platforms))


def _version_tuple(value: str) -> tuple[int, ...]:
    try:
        return tuple(int(part) for part in value.split("."))
    except ValueError as exc:
        raise PreparationError("official Preprod config has an invalid MinNodeVersion") from exc


def _postgres_healthcheck_command() -> str:
    """Check a real authenticated TCP query against the configured database."""
    return r"""set -eu
umask 077
passfile="$(mktemp /dev/shm/pgpass.XXXXXX)"
trap 'rm -f "$passfile"' EXIT
escape_pgpass() { sed -e 's/\\/\\\\/g' -e 's/:/\\:/g' "$1"; }
db="$(cat /run/secrets/postgres_db)"
user="$(cat /run/secrets/postgres_user)"
db_pgpass="$(printf '%s' "$db" | sed -e 's/\\/\\\\/g' -e 's/:/\\:/g')"
user_pgpass="$(printf '%s' "$user" | sed -e 's/\\/\\\\/g' -e 's/:/\\:/g')"
password="$(escape_pgpass /run/secrets/postgres_password)"
printf '%s:%s:%s:%s:%s\n' '127.0.0.1' '5432' "$db_pgpass" "$user_pgpass" "$password" > "$passfile"
PGPASSFILE="$passfile" psql -X -w -h 127.0.0.1 -p 5432 -U "$user" -d "$db" -v ON_ERROR_STOP=1 -qAt -c 'SELECT 1' | grep -qx 1"""


def prepare(base: Path) -> dict[str, Any]:
    """Prepare verified official Preprod config and compose service metadata.

    The caller owns the secret files and process lifecycle. This function only
    writes verified public source JSON and its provenance under ``base``.
    """
    base = Path(base).expanduser().resolve()
    config_directory = base / "config" / "cardano"
    try:
        config_directory.mkdir(parents=True, exist_ok=True, mode=0o700)
    except OSError as exc:
        raise PreparationError("unable to create public config directory") from exc

    source_records: dict[str, dict[str, str]] = {}
    parsed: dict[str, dict[str, Any]] = {}
    paths: dict[str, str] = {}
    for filename in CONFIG_FILES:
        path, checksum, content, fetched_at = _write_public_input(config_directory, filename)
        paths[filename] = str(path)
        parsed[filename] = content
        source_records[filename] = {
            "path": str(path),
            "sourceUrl": f"{PREPROD_BASE}/{filename}",
            "sha256": checksum,
            "fetchedAtUtc": fetched_at,
        }

    node_config = parsed["config.json"]
    if node_config.get("Protocol") != "Cardano" or node_config.get("RequiresNetworkMagic") != "RequiresMagic":
        raise PreparationError("official Preprod node config has unexpected network identity")
    if parsed["shelley-genesis.json"].get("networkMagic") != 1:
        raise PreparationError("official Preprod Shelley genesis has unexpected network magic")
    if parsed["shelley-genesis.json"].get("networkId") != "Testnet":
        raise PreparationError("official Preprod Shelley genesis has unexpected network ID")
    minimum_node = node_config.get("MinNodeVersion")
    if not isinstance(minimum_node, str) or _version_tuple(minimum_node) > _version_tuple(CARDANO_NODE_TAG):
        raise PreparationError("current official Preprod config exceeds the pinned Cardano node version")
    if parsed["db-sync-config.json"].get("NetworkName") != "preprod":
        raise PreparationError("official db-sync config is not for Preprod")

    # db-sync's published Docker example accepts DB_SYNC_CONFIG and mounts the
    # config directory. Make the official relative NodeConfigFile reference
    # explicit for the container path while retaining the untouched source JSON.
    derived_db_config_path = config_directory / "db-sync-config.runtime.json"
    expected_derived = dict(parsed["db-sync-config.json"])
    expected_derived["NodeConfigFile"] = "/config/cardano/config.json"
    derived_bytes = (json.dumps(expected_derived, indent=2, sort_keys=True) + "\n").encode()
    derived_hash = hashlib.sha256(derived_bytes).hexdigest()
    derived_provenance_path = config_directory / "db-sync-config.runtime.json.source.json"
    derived_metadata = {
        "derivedFrom": source_records["db-sync-config.json"],
        "transformation": "NodeConfigFile set to the mounted official node config path",
        "sha256": derived_hash,
    }
    if derived_db_config_path.exists() or derived_provenance_path.exists():
        if not derived_db_config_path.is_file() or not derived_provenance_path.is_file():
            raise PreparationError("incomplete existing derived db-sync config")
        try:
            old_metadata = json.loads(derived_provenance_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise PreparationError("invalid existing derived db-sync config provenance") from exc
        old_hash = hashlib.sha256(derived_db_config_path.read_bytes()).hexdigest()
        if old_hash != derived_hash or old_metadata != derived_metadata:
            raise PreparationError("existing derived db-sync config changed; refusing to overwrite")
    else:
        _atomic_create(derived_db_config_path, derived_bytes)
        _atomic_create(derived_provenance_path, (json.dumps(derived_metadata, indent=2) + "\n").encode())
    paths["db-sync-config.runtime.json"] = str(derived_db_config_path)

    node_image, node_platforms = _image_reference("ghcr.io", "intersectmbo/cardano-node", CARDANO_NODE_TAG)
    db_image, db_platforms = _image_reference(
        "ghcr.io", "intersectmbo/cardano-db-sync", DB_SYNC_TAG
    )
    pg_image, pg_platforms = _image_reference("registry-1.docker.io", "library/postgres", POSTGRES_TAG)

    if "linux/amd64" not in db_platforms:
        raise PreparationError("pinned db-sync image is unavailable for linux/amd64")
    node_arch = "arm64" if platform.machine().lower() in {"arm64", "aarch64"} else "amd64"
    if f"linux/{node_arch}" not in node_platforms:
        raise PreparationError("pinned Cardano node image is unavailable for this host architecture")
    if f"linux/{node_arch}" not in pg_platforms and "linux/amd64" not in pg_platforms:
        raise PreparationError("pinned PostgreSQL image has no compatible Linux platform")

    secrets_directory = base / "secrets"
    secret_paths = {name: str(secrets_directory / name) for name in ("postgres_db", "postgres_user", "postgres_password")}
    mounts = {
        "config": (str(config_directory), "/config/cardano", "ro"),
        "nodeDb": (str(base / "cardano-node"), "/data/db", "rw"),
        "nodeIpc": (str(base / "cardano-ipc"), "/ipc", "rw"),
        "dbSyncState": (str(base / "cardano-db-sync"), "/var/lib/cexplorer", "rw"),
        "postgresData": (str(base / "postgres"), "/var/lib/postgresql/data", "rw"),
    }
    node_config_path = "/config/cardano/config.json"
    topology_path = "/config/cardano/topology.json"
    services = {
        "cardano-node": {
            "image": node_image,
            "platform": f"linux/{node_arch}",
            "environment": {"NETWORK": "preprod"},
            "command": [
                "run", "--config", node_config_path,
                "--topology", topology_path,
                "--database-path", "/data/db",
                "--socket-path", "/ipc/node.socket",
                "--port", "3001",
                "--host-addr", "0.0.0.0",
            ],
            "volumes": [mounts["config"], mounts["nodeDb"], mounts["nodeIpc"]],
            "ports": ["3001:3001/tcp"],
            "mem_limit": "5g",
            "restart": "unless-stopped",
            "healthcheck": ["CMD-SHELL", "curl -fsS 127.0.0.1:12798/metrics"],
        },
        "postgres": {
            "image": pg_image,
            "platform": f"linux/{node_arch}",
            "environment": {
                "POSTGRES_DB_FILE": "/run/secrets/postgres_db",
                "POSTGRES_USER_FILE": "/run/secrets/postgres_user",
                "POSTGRES_PASSWORD_FILE": "/run/secrets/postgres_password",
                # PostgreSQL's default local socket trust is container-local;
                # all host connections, including health checks, require SCRAM.
                "POSTGRES_INITDB_ARGS": POSTGRES_INITDB_ARGS,
                "PGDATA": POSTGRES_DATA_DIRECTORY,
            },
            "secrets": list(secret_paths),
            "volumes": [mounts["postgresData"]],
            "mem_limit": "1g",
            "restart": "unless-stopped",
            "healthcheck": ["CMD-SHELL", _postgres_healthcheck_command()],
        },
        "cardano-db-sync": {
            "image": db_image,
            "platform": "linux/amd64",
            "environment": {
                "NETWORK": "preprod",
                "DB_SYNC_CONFIG": "/config/cardano/db-sync-config.runtime.json",
                "POSTGRES_HOST": "postgres",
                "POSTGRES_PORT": "5432",
            },
            "secrets": list(secret_paths),
            "volumes": [mounts["config"], mounts["dbSyncState"], (str(base / "cardano-ipc"), "/node-ipc", "rw")],
            "depends_on": {
                "cardano-node": {"condition": "service_healthy"},
                "postgres": {"condition": "service_healthy"},
            },
            "mem_limit": "4g",
            "restart": "unless-stopped",
        },
    }
    return {
        "network": "preprod",
        "versions": {
            "cardanoNode": CARDANO_NODE_TAG,
            "dbSync": DB_SYNC_TAG,
            "postgres": POSTGRES_TAG,
        },
        "services": services,
        "secrets": secret_paths,
        "inputs": {
            "officialFiles": source_records,
            "runtimeDbSyncConfig": {
                "path": str(derived_db_config_path),
                "containerPath": "/config/cardano/db-sync-config.runtime.json",
                "sha256": derived_hash,
                "sourceConfigSha256": source_records["db-sync-config.json"]["sha256"],
            },
            "paths": paths,
            "mounts": mounts,
            "imagePlatforms": {
                "cardanoNode": node_platforms,
                "dbSync": db_platforms,
                "postgres": pg_platforms,
            },
            "networkMagic": 1,
            "minimumNodeVersion": minimum_node,
            "preparedAtUtc": _utc_now(),
        },
    }

