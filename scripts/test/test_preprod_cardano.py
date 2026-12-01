import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from scripts.midnight import preprod_cardano


class PublicInputCacheTests(unittest.TestCase):
    def test_postgres_healthcheck_validates_authenticated_database_over_tcp(self):
        command = preprod_cardano._postgres_healthcheck_command()
        self.assertIn("PGPASSFILE=", command)
        self.assertIn("mktemp /dev/shm/pgpass.", command)
        self.assertIn("-h 127.0.0.1", command)
        self.assertIn("-d \"$db\"", command)
        self.assertIn("SELECT 1", command)
        self.assertNotIn("pg_isready", command)
        self.assertEqual(preprod_cardano.POSTGRES_INITDB_ARGS, "--auth-host=scram-sha-256")

    def test_download_writes_provenance_and_reuses_verified_bytes(self):
        body = b'{"NetworkName":"preprod"}\n'
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(preprod_cardano, "_request", return_value=(body, {})) as request:
                path, checksum, parsed, fetched_at = preprod_cardano._write_public_input(
                    directory, "db-sync-config.json"
                )
                self.assertEqual(parsed, {"NetworkName": "preprod"})
                self.assertEqual(checksum, hashlib.sha256(body).hexdigest())
                self.assertTrue(fetched_at.endswith("Z"))
                self.assertEqual(request.call_count, 1)
                path2, checksum2, parsed2, fetched_at2 = preprod_cardano._write_public_input(
                    directory, "db-sync-config.json"
                )
                self.assertEqual((path2, checksum2, parsed2, fetched_at2), (path, checksum, parsed, fetched_at))
                self.assertEqual(request.call_count, 1)

    def test_changed_cached_source_is_refused_without_overwrite(self):
        body = b'{"NetworkName":"preprod"}\n'
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(preprod_cardano, "_request", return_value=(body, {})):
                path, _, _, _ = preprod_cardano._write_public_input(directory, "config.json")
            path.write_bytes(b'{"NetworkName":"mainnet"}\n')
            with self.assertRaisesRegex(preprod_cardano.PreparationError, "mismatched provenance"):
                preprod_cardano._write_public_input(directory, "config.json")
            self.assertEqual(path.read_bytes(), b'{"NetworkName":"mainnet"}\n')

    def test_existing_untracked_file_is_never_replaced(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            path = directory / "config.json"
            path.write_text('{"operator":"local"}\n', encoding="utf-8")
            with patch.object(preprod_cardano, "_request") as request:
                with self.assertRaisesRegex(preprod_cardano.PreparationError, "incomplete existing"):
                    preprod_cardano._write_public_input(directory, "config.json")
                request.assert_not_called()

    def test_staging_collision_file_is_preserved(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            destination = directory / "config.json"
            collision = directory / f".{destination.name}.tmp-{preprod_cardano.os.getpid()}"
            collision.write_bytes(b"operator-owned staging data")

            with self.assertRaisesRegex(preprod_cardano.PreparationError, "temporary preparation path"):
                preprod_cardano._atomic_create(destination, b"new public config")

            self.assertEqual(collision.read_bytes(), b"operator-owned staging data")
            self.assertFalse(destination.exists())


if __name__ == "__main__":
    unittest.main()
