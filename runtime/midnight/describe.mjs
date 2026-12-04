// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { describeAbi } from './abi.mjs';
import { fail, validateProfile, runtimePins } from './config.mjs';

/** The descriptor is authority; the loader checks its bytes before importing. */
export async function checkedContract({ validatedBundle, profile, network, env, dependencies = {} }) {
  if (profile) {
    validateProfile({ profile, network });
    const pinned = validatedBundle?.manifest?.profile;
    if (pinned?.networkId !== profile.networkId || pinned.irMinor !== profile.irMinor) fail('PACKAGE');
    for (const key of Object.keys(runtimePins)) if (pinned.runtime?.[key] !== profile.runtime[key]) fail('PACKAGE');
    for (const key of ['kind', 'format', 'major', 'minor', 'revision'])
      if (pinned.serializer?.[key] !== profile.serializer?.[key]) fail('PACKAGE');
    if (pinned.zkir?.version !== profile.zkir.version ||
        (profile.zkir.sha256 && pinned.zkir.sha256 !== profile.zkir.sha256)) fail('PACKAGE');
  } else if (network && validatedBundle?.manifest?.profile?.networkId !== network) fail('PACKAGE');
  const load = dependencies.loadCheckedContract ?? (await import('./loader.mjs')).loadCheckedContract;
  return load({ validatedBundle, env });
}

/** Metadata does not require credentials, a wallet, witnesses, or a prover. */
export async function describe(options) {
  const loaded = await checkedContract(options);
  return {
    packageDigest: loaded.packageDigest,
    networkId: options.validatedBundle.manifest.profile.networkId,
    ...(options.contractAddress ? { contractAddress: options.contractAddress } : {}),
    ...describeAbi({ abi: loaded.abi }),
    circuits: loaded.circuits,
  };
}
