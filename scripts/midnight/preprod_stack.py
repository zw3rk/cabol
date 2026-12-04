#!/usr/bin/env python3
"""Manage the private, persistent CABOL Preprod follower/indexer stack.

No wallet material is mounted in these services. Startup is not catch-up or
deployment qualification. All commands are bounded; the requested daemons
persist until explicitly stopped. Raw container logs stay outside Git.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import secrets
import subprocess
import sys
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

from preprod_cardano import prepare as prepare_cardano, _image_reference

PROJECT = "cabol-midnight-preprod"
LABEL = "cabol.preprod"
OWNER = "selfhost"
NODE_IMAGE = "midnightntwrk/midnight-node@sha256:eeaf8e3c5b6bb4a6eb53daa3d15c66e68e751014890fb76f42f3c021da7cebf5"
INDEXER_IMAGES = {
    "chain-indexer": "midnightntwrk/chain-indexer@sha256:2b61161177dee38e43ef2ff04211bd33cf9900f5c8652c360318ae116dcb067c",
    "indexer-api": "midnightntwrk/indexer-api@sha256:eaf0eeeaeb3733f474e602ead0e02b68e23004a826953a5e7c976a226da9acff",
    "wallet-indexer": "midnightntwrk/wallet-indexer@sha256:48bc757bc57e4a81671201f0c626a3297a3b8819b5d48c4e53bcaa2d80f3e662",
}
INDEXER_TAG = "4.3.800-rc.1"
DEFAULT_BASE = Path.home() / ".local/share/cabol-midnight-preprod"
GENESIS = "0xdf831b09a8baa92badf47762ce5ac439b7e47e3ed3d39600cfdd44fad552361b"


class StackError(RuntimeError):
    pass


def clean_env():
    return {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "HOME": str(Path.home())}


def command(args, *, timeout=120, capture=False):
    try:
        result = subprocess.run(args, env=clean_env(), capture_output=capture,
                                text=True, timeout=timeout, check=False)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise StackError("bounded command failed: " + type(error).__name__) from None
    if result.returncode:
        raise StackError("command failed: " + str(args[0]) + " (exit " + str(result.returncode) + ")")
    return result.stdout if capture else None


def base_directory(path):
    path = path.expanduser().absolute()
    if path.is_symlink():
        raise StackError("data root must be a real directory")
    path.mkdir(mode=0o700, parents=True, exist_ok=True)
    path = path.resolve()
    if path.stat().st_uid != os.getuid() or path.stat().st_mode & 0o077:
        raise StackError("data root must be owned by this user, mode0700")
    for parent in (path, *path.parents):
        if (parent / ".git").exists():
            raise StackError("private data must stay outside Git")
    return path


def write_file(path, data, *, secret=False):
    """Create once. Public generated files may only be reused byte-for-byte."""
    if path.is_symlink():
        raise StackError("refusing symlink: " + path.name)
    if path.exists():
        if not path.is_file() or path.stat().st_uid != os.getuid() or path.stat().st_mode & 0o077:
            raise StackError("existing file is not private/user-owned: " + path.name)
        if not secret and path.read_bytes() != data:
            raise StackError("existing generated file differs: " + path.name)
        return
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, "wb") as stream:
        stream.write(data)


def json_file(path, value):
    write_file(path, (json.dumps(value, indent=2, sort_keys=True) + "\n").encode())


def compose(base, args, *, timeout=120, capture=False):
    return command(["docker", "compose", "--project-name", PROJECT,
                    "-f", str(base / "compose.json"), *args], timeout=timeout, capture=capture)


def normalized_service(name, spec):
    spec = dict(spec)
    spec["container_name"] = "cabol-preprod-" + name
    spec["labels"] = {LABEL: OWNER}
    spec["logging"] = {"driver": "json-file", "options": {"max-size": "10m", "max-file": "3"}}
    if "volumes" in spec:
        volumes = []
        for volume in spec["volumes"]:
            if isinstance(volume, (list, tuple)) and len(volume) == 3:
                source, target, mode = volume
                volumes.append({"type": "bind", "source": source, "target": target, "read_only": mode == "ro"})
            else:
                volumes.append(volume)
        spec["volumes"] = volumes
    if isinstance(spec.get("healthcheck"), list):
        # Compose performs variable interpolation before the container shell.
        # Preserve the healthcheck's own local variables and substitutions.
        check = [item.replace("$", "$$") if isinstance(item, str) else item
                 for item in spec["healthcheck"]]
        spec["healthcheck"] = {"test": check, "interval": "10s",
                               "timeout": "5s", "retries": 12, "start_period": "30s"}
    return spec


def prepare(base):
    for name in ["config", "secrets", "logs", "node", "indexer", "cardano-node",
                 "cardano-ipc", "cardano-db-sync", "postgres", "nats"]:
        path = base / name
        if path.is_symlink():
            raise StackError("refusing symlink directory: " + name)
        path.mkdir(mode=0o700, exist_ok=True)
    cardano_path = base / "config/cardano-services.json"
    if cardano_path.exists():
        cardano = json.loads(cardano_path.read_text())
        if cardano.get("network") != "preprod":
            raise StackError("cached mainchain preparation is not Preprod")
        for row in cardano["inputs"]["officialFiles"].values():
            if hashlib.sha256(Path(row["path"]).read_bytes()).hexdigest() != row["sha256"]:
                raise StackError("cached mainchain input changed")
        derived = cardano["inputs"]["runtimeDbSyncConfig"]
        derived_path = Path(derived["path"]).resolve()
        if not derived_path.is_relative_to(base / "config/cardano") or hashlib.sha256(derived_path.read_bytes()).hexdigest() != derived["sha256"]:
            raise StackError("cached mounted db-sync runtime input changed")
    else:
        cardano = prepare_cardano(base)
        json_file(cardano_path, cardano)
    for name, value in {"postgres_db": "cexplorer\n", "postgres_user": "cabol\n"}.items():
        write_file(base / "secrets" / name, value.encode())
    for name in ["postgres_password", "indexer_secret", "nats_password"]:
        write_file(base / "secrets" / name, (secrets.token_hex(32) + "\n").encode(), secret=True)
        if not re.fullmatch(r"[0-9a-f]{64}\n?", (base / "secrets" / name).read_text()):
            raise StackError("existing secret has an invalid format: " + name)

    # Keep the encryption key stable across restarts. Secrets enter the process
    # only from mounted private files, never Docker's stored environment.
    write_file(base / "config/run-indexer.sh", b'''#!/bin/sh
set -eu
export APP__INFRA__STORAGE__PASSWORD="$(cat /run/secrets/postgres_password)"
export APP__INFRA__PUB_SUB__PASSWORD="$(cat /run/secrets/nats_password)"
export APP__INFRA__SECRET="$(cat /run/secrets/indexer_secret)"
exec "$@"
''')
    write_file(base / "config/run-node.sh", b'''#!/bin/bash
set -eu
export DB_SYNC_POSTGRES_CONNECTION_STRING="postgresql://cabol:$(cat /run/secrets/postgres_password)@postgres:5432/cexplorer"
exec /midnight-node "$@"
''')
    # The official NATS image contains only its server binary. Its private
    # configuration supplies authentication without a shell or stored Docker
    # environment value. The file stays mode0600 outside the repository.
    nats_password = (base / "secrets/nats_password").read_text().strip()
    write_file(base / "config/nats.conf", (
        'port: 4222\nauthorization { user: indexer, password: "' + nats_password +
        '" }\njetstream { store_dir: /data, max_mem_store: 64MB, max_file_store: 4GB }\n').encode())
    write_file(base / "config/10-indexer.sql", b"CREATE DATABASE midnight_indexer OWNER cabol;\n")

    res = base / "config/midnight-res"
    if not res.exists():
        command(["docker", "pull", NODE_IMAGE], timeout=300)
        cid = command(["docker", "create", "--label", LABEL + "=" + OWNER,
                       "--entrypoint", "/bin/true", NODE_IMAGE], capture=True).strip()
        try:
            command(["docker", "cp", cid + ":/res", str(res)], timeout=60)
        finally:
            command(["docker", "rm", cid])
    raw = json.loads((res / "preprod/chain-spec-raw.json").read_text())
    if raw.get("id") != "midnight_preprod" or raw.get("name") != "Midnight Preprod" or not raw.get("bootNodes"):
        raise StackError("bundled Midnight specification is not Preprod")

    nats_path = base / "config/nats-image.json"
    if nats_path.exists():
        nats_image = json.loads(nats_path.read_text())["image"]
    else:
        nats_image, platforms = _image_reference("registry-1.docker.io", "library/nats", "2.12.3")
        if "linux/arm64" not in platforms:
            raise StackError("NATS image has no native arm64 platform")
        json_file(nats_path, {"image": nats_image, "tag": "2.12.3", "platforms": platforms})

    services = {name: normalized_service(name, value) for name, value in cardano["services"].items()}
    # The public follower does not need an inbound Cardano port on the host.
    services["cardano-node"].pop("ports", None)
    services["cardano-node"]["cpus"] = 2
    services["cardano-db-sync"]["cpus"] = 2
    services["postgres"]["cpus"] = 1
    services["cardano-node"]["entrypoint"] = ["cardano-node"]
    services["cardano-node"]["healthcheck"]["test"] = [
        "CMD", "cardano-cli", "latest", "query", "tip", "--testnet-magic", "1", "--socket-path", "/ipc/node.socket"]
    services["postgres"]["volumes"].append({"type": "bind", "source": str(base / "config/10-indexer.sql"),
                                               "target": "/docker-entrypoint-initdb.d/10-indexer.sql", "read_only": True})

    services["node"] = normalized_service("node", {
        "image": NODE_IMAGE, "platform": "linux/arm64", "entrypoint": ["/bin/bash", "/config/run-node.sh"],
        "command": ["--chain", "/res/preprod/chain-spec-raw.json", "--base-path", "/node",
                    "--state-pruning", "archive", "--blocks-pruning", "archive", "--rpc-port", "9944",
                    # The RPC host filter rejects Docker's forwarded port
                    # under restricted CORS. Safe methods and the host's
                    # loopback-only published port bound this follower endpoint.
                    "--rpc-external", "--rpc-methods", "Safe", "--rpc-cors", "all",
                    "--pool-limit", "35", "--no-private-ip",
                    "--name", "cabol-preprod-follower"],
        # PostgreSQL has no host-published port. Permit its non-TLS connection
        # only within this stack's private bridge; the follower stays enabled.
        "environment": {"CFG_PRESET": "preprod", "CARDANO_SECURITY_PARAMETER": "2160",
                        "ALLOW_NON_SSL": "true", "RUST_LOG": "info"},
        "volumes": [(str(base / "node"), "/node", "rw"), (str(base / "config"), "/config", "ro")],
        "secrets": ["postgres_password"], "ports": ["127.0.0.1:29444:9944"],
        "depends_on": {"postgres": {"condition": "service_healthy"}}, "mem_limit": "2g", "cpus": 2,
        "restart": "unless-stopped"})
    services["nats"] = normalized_service("nats", {
        "image": nats_image, "platform": "linux/arm64", "entrypoint": ["/nats-server"],
        "command": ["--config", "/config/nats.conf"],
        "volumes": [(str(base / "config/nats.conf"), "/config/nats.conf", "ro"),
                    (str(base / "nats"), "/data", "rw")],
        "mem_limit": "256m", "restart": "unless-stopped"})

    for name, image in INDEXER_IMAGES.items():
        service = {
            "image": image, "platform": "linux/arm64", "entrypoint": ["/bin/sh", "/config/run-indexer.sh"],
            "command": ["entrypoint.sh"],
            "environment": {"APP__APPLICATION__NETWORK_ID": "preprod", "APP__INFRA__NODE__URL": "ws://node:9944",
                            "APP__INFRA__STORAGE__HOST": "postgres", "APP__INFRA__STORAGE__DBNAME": "midnight_indexer",
                            "APP__INFRA__STORAGE__USER": "cabol", "APP__INFRA__PUB_SUB__URL": "nats:4222",
                            "APP__INFRA__PUB_SUB__USERNAME": "indexer", "RUST_LOG": "info"},
            "volumes": [(str(base / "config"), "/config", "ro")],
            "secrets": ["postgres_password", "indexer_secret", "nats_password"],
            "depends_on": {"postgres": {"condition": "service_healthy"}, "nats": {"condition": "service_started"}},
            "mem_limit": "768m", "cpus": 1, "restart": "unless-stopped",
        }
        if name == "indexer-api":
            service["ports"] = ["127.0.0.1:28088:8088"]
        services[name] = normalized_service(name, service)

    secret_paths = {**cardano["secrets"], **{name: str(base / "secrets" / name) for name in ["indexer_secret", "nats_password"]}}
    definition = {"name": PROJECT, "services": services,
                  "secrets": {key: {"file": value} for key, value in secret_paths.items()}}
    json_file(base / "compose.json", definition)
    compose(base, ["config", "--quiet"])
    json_file(base / "stack-pins.json", {"network": "preprod", "node": "1.0.400", "indexer": INDEXER_TAG,
              "indexerReleaseClass": "security-release-candidate", "expectedGenesis": GENESIS,
              "images": {name: spec["image"] for name, spec in services.items()},
              "chainSpecSha256": hashlib.sha256((res / "preprod/chain-spec-raw.json").read_bytes()).hexdigest()})
    print("Prepared private Preprod stack; no wallet mounted; compose schema validated.", flush=True)


def probe(url, payload):
    try:
        request = urllib.request.Request(url, data=json.dumps(payload).encode(), headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(request, timeout=5) as response:
            return json.loads(response.read(262144))
    except Exception as error:
        return {"probeFailureClass": type(error).__name__}


def container_json(args):
    try:
        return json.loads(command(["docker", "exec", *args], timeout=15, capture=True))
    except (StackError, ValueError):
        return {"probeFailureClass": "CONTAINER_QUERY_FAILED"}


def same_block_hash(left, right):
    # Substrate prefixes hashes with 0x; the indexer returns bare hex.
    def canonical(value):
        if not isinstance(value, str):
            return None
        value = value.removeprefix("0x").lower()
        return value if re.fullmatch(r"[0-9a-f]{64}", value) else None
    left, right = canonical(left), canonical(right)
    return left is not None and right is not None and left == right


def status(base, ws_node=None):
    listing = command(["docker", "ps", "-a", "--filter", "label=" + LABEL + "=" + OWNER,
                       "--format", "{{json .}}"], capture=True)
    rows = [json.loads(line) for line in listing.splitlines() if line.strip()]
    rpc = {}
    for method, params in [("system_chain", []), ("system_health", []), ("system_syncState", []),
                           ("chain_getBlockHash", [0]), ("chain_getHeader", []), ("state_getRuntimeVersion", [])]:
        result = probe("http://127.0.0.1:29444", {"jsonrpc": "2.0", "id": 1, "method": method, "params": params})
        rpc[method] = result.get("result", {"failureClass": result.get("probeFailureClass", "RPC_ERROR")})
    indexer = probe("http://127.0.0.1:28088/api/v4/graphql", {"query": "{ block { height hash } }"})
    cardano = container_json(["cabol-preprod-cardano-node", "cardano-cli", "latest", "query", "tip",
                              "--testnet-magic", "1", "--socket-path", "/ipc/node.socket"])
    db_sync = container_json(["cabol-preprod-postgres", "psql", "-X", "-U", "cabol", "-d", "cexplorer", "-qAt",
                              "-c", "SELECT row_to_json(t) FROM (SELECT block_no, slot_no, time FROM block ORDER BY id DESC LIMIT 1) t"])
    ws = {"state": "not-checked"}
    if ws_node:
        try:
            ws = json.loads(command([str(ws_node), str(Path(__file__).with_name("preprod_ws.mjs"))],
                                    timeout=10, capture=True))
        except (StackError, ValueError):
            ws = {"state": "probe-failed"}
    try:
        best = int(rpc["chain_getHeader"]["number"], 16)
        best_hash = probe("http://127.0.0.1:29444", {
            "jsonrpc": "2.0", "id": 1, "method": "chain_getBlockHash", "params": [best]})
        rpc["chain_getBlockHash_best"] = best_hash.get("result")
        block = indexer["data"]["block"]
        parity = type(block["height"]) is int and block["height"] == best and same_block_hash(
            block["hash"], rpc["chain_getBlockHash_best"])
    except (KeyError, TypeError, ValueError):
        best, parity = None, False
    try:
        age = (datetime.now(timezone.utc) - datetime.fromisoformat(db_sync["time"]).replace(tzinfo=timezone.utc)).total_seconds()
        mainchain_ready = cardano["syncProgress"] == "100.00" and -60 <= age <= 300
    except (KeyError, TypeError, ValueError):
        age, mainchain_ready = None, False
    health = rpc["system_health"]
    ready = (mainchain_ready and rpc["chain_getBlockHash"] == GENESIS and parity
             and best is not None and best > 0
             and isinstance(health, dict) and health.get("isSyncing") is False
             and health.get("peers", 0) > 0 and ws.get("state") == "acknowledged"
             and len(rows) == 8 and all(row["State"] == "running" for row in rows))
    value = {"network": "preprod", "containers": [{"name": row["Names"], "state": row["State"], "status": row["Status"]} for row in rows],
             "cardano": cardano, "dbSync": db_sync, "dbSyncTipAgeSeconds": age,
             "mainchainCaughtUp": mainchain_ready, "node": rpc, "indexer": indexer, "indexerWebSocket": ws,
             "indexerAtNodeBest": parity, "providerReady": ready, "expectedGenesis": GENESIS,
             "genesisMatched": rpc["chain_getBlockHash"] == GENESIS,
             "walletReady": "not-tested", "deploymentQualified": False, "observedEpochSeconds": int(time.time())}
    print(json.dumps(value, indent=2), flush=True)
    return value


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["prepare", "up", "status", "stop"])
    parser.add_argument("--base", type=Path, default=DEFAULT_BASE)
    parser.add_argument("--pull", action="store_true", help="Pull digest-pinned images before startup")
    parser.add_argument("--ws-node", type=Path, help="Node.js22+ binary for the bounded GraphQL WebSocket check")
    args = parser.parse_args()
    try:
        base = base_directory(args.base)
        if args.action == "prepare":
            prepare(base)
        elif args.action == "up":
            if not (base / "compose.json").is_file():
                raise StackError("run prepare first")
            if args.pull:
                compose(base, ["pull"], timeout=900)
            compose(base, ["up", "-d"], timeout=180)
            status(base, args.ws_node)
        elif args.action == "status":
            status(base, args.ws_node)
        else:
            # Stop only this named project; retain databases and source pins.
            compose(base, ["stop", "--timeout", "30"], timeout=180)
    except (StackError, OSError, ValueError) as error:
        print("Preprod stack setup failed: " + type(error).__name__ + ": " + str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
