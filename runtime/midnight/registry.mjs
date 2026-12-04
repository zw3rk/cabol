// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import {
  readFile,
  mkdir,
  lstat,
  realpath,
  open,
  rename,
  rm,
} from "node:fs/promises";
import { join, resolve, relative, isAbsolute } from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { atomicJson, keyOf, withStateLock, publicReceipt } from "./journal.mjs";
import { fail, identifier } from "./config.mjs";
const digest = (bytes) => createHash("sha256").update(bytes).digest("hex");
const registryPath = ({ stateDirectory, networkId, contractAddress }) =>
  join(
    stateDirectory,
    "deployments",
    `${keyOf(networkId, contractAddress)}.json`,
  );
export async function registerDeployment({ stateDirectory, deployment }) {
  return withStateLock({
    stateDirectory,
    action: async () => {
      const {
        networkId,
        contractAddress,
        packageDigest,
        bundleRoot,
        operationId,
        privateStateId,
        accountId,
      } = deployment;
      for (const x of [networkId, operationId, privateStateId, accountId])
        identifier(x);
      if (!/^[a-f0-9]{64}$/.test(packageDigest) || !isAbsolute(bundleRoot))
        fail("INPUT");
      if (
        deployment.bindingKind !== undefined &&
        deployment.bindingKind !== "attached"
      )
        fail("INPUT");
      publicReceipt({ contractAddress });
      const record = {
        format: "cabol-midnight-deployment",
        version: 1,
        networkId,
        contractAddress,
        packageDigest,
        bundleRoot,
        operationId,
        privateStateId,
        accountId,
        receipt: publicReceipt(deployment.receipt),
        ...(deployment.bindingKind === "attached"
          ? { bindingKind: "attached" }
          : {}),
      };
      await mkdir(join(stateDirectory, "deployments"), {
        recursive: true,
        mode: 0o700,
      });
      const path = registryPath({ stateDirectory, networkId, contractAddress });
      try {
        const old = JSON.parse(await readFile(path, "utf8"));
        if (JSON.stringify(old) !== JSON.stringify(record)) fail("PACKAGE");
        return old;
      } catch (e) {
        if (e.code !== "ENOENT") throw e;
      }
      await atomicJson({ path, value: record });
      return record;
    },
  });
}
export async function resolveDeployment({
  stateDirectory,
  networkId,
  contractAddress,
  allowMissing = false,
}) {
  identifier(networkId);
  publicReceipt({ contractAddress });
  try {
    const record = JSON.parse(
      await readFile(
        registryPath({ stateDirectory, networkId, contractAddress }),
        "utf8",
      ),
    );
    if (
      record.format !== "cabol-midnight-deployment" ||
      record.version !== 1 ||
      record.networkId !== networkId ||
      record.contractAddress !== contractAddress
    )
      fail("PACKAGE");
    for (const field of ["operationId", "privateStateId", "accountId"])
      identifier(record[field]);
    if (
      !/^[a-f0-9]{64}$/.test(record.packageDigest) ||
      !isAbsolute(record.bundleRoot) ||
      (record.bindingKind !== undefined && record.bindingKind !== "attached") ||
      !record.receipt ||
      typeof record.receipt !== "object" ||
      Array.isArray(record.receipt)
    )
      fail("PACKAGE");
    publicReceipt(record.receipt);
    return record;
  } catch (error) {
    if (allowMissing === true && error.code === "ENOENT") return null;
    fail("PACKAGE");
  }
}
/** Rechecks only the OCaml-validated byte descriptor. Does not import package
 * code or create a second semantic package acceptance policy. */
export async function cacheBundle({ stateDirectory, validatedBundle }) {
  const b = validatedBundle;
  if (
    b?.format !== "cabol-midnight-validated-bundle" ||
    b.version !== 1 ||
    !isAbsolute(b.root) ||
    !/^[a-f0-9]{64}$/.test(b.packageDigest) ||
    !Array.isArray(b.files)
  )
    fail("PACKAGE");
  return withStateLock({
    stateDirectory,
    action: async () => {
      const root = await realpath(b.root),
        manifest = await readFile(join(root, "manifest.json"));
      if (digest(manifest) !== b.packageDigest) fail("PACKAGE");
      const parent = join(stateDirectory, "bundles"),
        dest = join(parent, b.packageDigest),
        stage = join(parent, `.stage-${randomUUID()}`);
      await mkdir(stage, { recursive: true, mode: 0o700 });
      try {
        const paths = new Set();
        for (const file of [
          ...b.files,
          {
            path: "manifest.json",
            sha256: b.packageDigest,
            size: manifest.length,
          },
        ]) {
          if (file.path === "manifest.json" && paths.has(file.path)) continue;
          if (
            typeof file.path !== "string" ||
            isAbsolute(file.path) ||
            file.path
              .split(/[\\/]/)
              .some((p) => !p || p === "." || p === "..") ||
            paths.has(file.path)
          )
            fail("PACKAGE");
          paths.add(file.path);
          const source = resolve(root, file.path),
            actual = await realpath(source);
          if (
            relative(root, actual).startsWith("..") ||
            !(await lstat(source)).isFile()
          )
            fail("PACKAGE");
          const bytes = await readFile(source);
          if (bytes.length !== file.size || digest(bytes) !== file.sha256)
            fail("PACKAGE");
          const output = join(stage, file.path);
          await mkdir(join(output, ".."), { recursive: true, mode: 0o700 });
          const f = await open(output, "wx", 0o600);
          try {
            await f.writeFile(bytes);
            await f.sync();
          } finally {
            await f.close();
          }
        }
        try {
          await rename(stage, dest);
        } catch (e) {
          if (!["EEXIST", "ENOTEMPTY"].includes(e.code)) throw e;
          for (const path of paths) {
            const existing = await readFile(join(dest, path)),
              staged = await readFile(join(stage, path));
            if (!existing.equals(staged)) fail("PACKAGE");
          }
        }
        return await realpath(dest);
      } catch {
        fail("PACKAGE");
      } finally {
        await rm(stage, { recursive: true, force: true });
      }
    },
  });
}
