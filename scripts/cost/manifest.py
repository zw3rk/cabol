"""Core-tier cases: the five locked fixtures and family contracts FC00–FC07.

A case with an empty ``accepting`` tuple and a ``note`` has no accepting
context yet. The note says what was tried. Contexts are names from
``cost.contexts.named_context``.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Optional, Sequence


def repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


SUFFIX_LANGUAGE = {
    ".cabol": "cabol",
    ".pascard": "pascard",
    ".abas": "adabasic",
    ".karda": "karda",
    ".clog": "cardalog",
}


@dataclass(frozen=True)
class Case:
    id: str
    language: str
    source: str
    compiler: str
    accepting: tuple[str, ...] = ()
    rejecting: tuple[str, ...] = ()
    vesting_fixture: bool = False
    compile_args: tuple[str, ...] = ()
    binary: Optional[str] = None
    note: Optional[str] = None
    params_json: Optional[str] = None
    profile: Optional[str] = None


def _case(
    source: str,
    *,
    case_id: str,
    accepting: Sequence[str] = (),
    rejecting: Sequence[str] = (),
    vesting_fixture: bool = False,
    compile_args: Sequence[str] = (),
    note: Optional[str] = None,
    params_json: Optional[str] = None,
    profile: Optional[str] = None,
) -> Case:
    language = SUFFIX_LANGUAGE[Path(source).suffix]
    return Case(
        id=case_id,
        language=language,
        source=source,
        compiler=language,
        accepting=tuple(accepting),
        rejecting=tuple(rejecting),
        vesting_fixture=vesting_fixture,
        compile_args=tuple(compile_args),
        note=note,
        params_json=params_json,
        profile=profile,
    )


def _locked(language: str, suffix: str) -> Case:
    return _case(
        f"test/family/locked_fc01/family_vesting_claim.{suffix}",
        case_id=f"locked-fc01-{language}",
        accepting=("vesting_claim",),
        rejecting=("vesting_unsigned", "vesting_early"),
        vesting_fixture=True,
    )


# Assignments filled after each candidate was run through the compiler and
# pluc. An empty accepting list is a recorded gap, not a guessed context.
_FAMILY: tuple[Case, ...] = (
    _locked("cabol", "cabol"),
    _locked("pascard", "pascard"),
    _locked("adabasic", "abas"),
    _locked("karda", "karda"),
    _locked("cardalog", "clog"),
)


def cases() -> list[Case]:
    """Cases in a stable order: locked fixtures, then FC00–FC07 by path."""
    found = list(_FAMILY) + list(_FAMILY_CASES)
    found.sort(key=lambda case: case.id)
    return found


def select_cases(only: Optional[Sequence[str]]) -> list[Case]:
    """Manifest cases, or the named subset. An unknown id is an error."""
    found = cases()
    if not only:
        return found
    known = {case.id for case in found}
    missing = [name for name in only if name not in known]
    if missing:
        raise SystemExit("unknown case: " + ", ".join(missing))
    wanted = set(only)
    return [case for case in found if case.id in wanted]


def declared_gap(case: Case) -> bool:
    """A manifest gap: no context is assigned, and the note says why.

    These five rows are excluded coverage. They are not script verdicts.
    """
    return not case.accepting and not case.rejecting and bool(case.note)


# Each accepting name was accepted by pluc on the bin3 compilers.
# An empty accepting tuple is a gap: the note says what was tried.
_FACTORY = (
    "unsupported: adabasic refuses --params for this factory PARAMETER "
    "binding (ABAS-PARAM-SIDECAR-SCOPE). The one-argument program returns "
    "a function, not a unit result, so it is excluded until a fully "
    "applied validator exists"
)

_FAMILY_CASES: tuple[Case, ...] = (
    # FC00. CABOL's linkage projects a one-byte datum and redeemer, so the
    # empty spending context fails that projection.
    _case("examples/family/contracts/FC00-always-accept/adabasic/port.abas", case_id="fc00-adabasic-port", accepting=("spending_empty",), rejecting=("purpose_minting",)),
    _case("examples/family/contracts/FC00-always-accept/cabol/ref.cabol", case_id="fc00-cabol-ref", accepting=("fc00_byte",), rejecting=("purpose_minting",)),
    _case("examples/family/contracts/FC00-always-accept/cardalog/port.clog", case_id="fc00-cardalog-port", accepting=("spending_empty",), rejecting=("purpose_minting",)),
    _case("examples/family/contracts/FC00-always-accept/karda/port.karda", case_id="fc00-karda-port", accepting=("spending_empty",), rejecting=("purpose_minting",)),
    _case("examples/family/contracts/FC00-always-accept/pascard/port.pascard", case_id="fc00-pascard-port", accepting=("spending_empty",), rejecting=("purpose_minting",)),
    # FC01 claim and port. CABOL's reference is strict AFTER the deadline.
    _case("examples/family/contracts/FC01-vesting/adabasic/claim.abas", case_id="fc01-adabasic-claim", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/adabasic/port.abas", case_id="fc01-adabasic-port", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/adabasic/refund.abas", case_id="fc01-adabasic-refund", accepting=("refund_custodian",), rejecting=("refund_other",)),
    _case("examples/family/contracts/FC01-vesting/cabol/ref.cabol", case_id="fc01-cabol-ref", accepting=("vesting_claim",), rejecting=("vesting_at_deadline", "vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/cardalog/claim.clog", case_id="fc01-cardalog-claim", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early"), profile="cardalog-source"),
    _case("examples/family/contracts/FC01-vesting/cardalog/port.clog", case_id="fc01-cardalog-port", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early"), profile="cardalog-source"),
    _case("examples/family/contracts/FC01-vesting/cardalog/refund.clog", case_id="fc01-cardalog-refund", accepting=("refund_custodian",), rejecting=("refund_other",)),
    _case("examples/family/contracts/FC01-vesting/karda/claim.karda", case_id="fc01-karda-claim", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/karda/port.karda", case_id="fc01-karda-port", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/karda/refund.karda", case_id="fc01-karda-refund", accepting=("refund_custodian",), rejecting=("refund_other",)),
    _case("examples/family/contracts/FC01-vesting/pascard/claim.pascard", case_id="fc01-pascard-claim", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/pascard/port.pascard", case_id="fc01-pascard-port", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC01-vesting/pascard/refund.pascard", case_id="fc01-pascard-refund", accepting=("refund_custodian",), rejecting=("refund_other",)),
    # FC02. The four ports compare the redeemer bytes. CABOL unwraps a
    # constructor whose field is the message.
    _case("examples/family/contracts/FC02-hello-owner/adabasic/port.abas", case_id="fc02-adabasic-port", accepting=("hello_ok",), rejecting=("hello_bad_message", "hello_unsigned")),
    _case("examples/family/contracts/FC02-hello-owner/cabol/ref.cabol", case_id="fc02-cabol-ref", accepting=("hello_constr",), rejecting=("hello_padded_constr",)),
    _case("examples/family/contracts/FC02-hello-owner/cardalog/port.clog", case_id="fc02-cardalog-port", accepting=("hello_ok",), rejecting=("hello_bad_message", "hello_unsigned")),
    _case("examples/family/contracts/FC02-hello-owner/karda/port.karda", case_id="fc02-karda-port", accepting=("hello_ok",), rejecting=("hello_bad_message", "hello_unsigned")),
    _case("examples/family/contracts/FC02-hello-owner/pascard/port.pascard", case_id="fc02-pascard-port", accepting=("hello_ok",), rejecting=("hello_bad_message", "hello_unsigned")),
    # FC03. CABOL reads the authorized keys from a datum list.
    _case("examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas", case_id="fc03-adabasic-port", accepting=("multisig_two",), rejecting=("multisig_one",)),
    _case("examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol", case_id="fc03-cabol-ref", accepting=("cabol_multisig",), rejecting=("cabol_multisig_one",)),
    _case("examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog", case_id="fc03-cardalog-port", accepting=("multisig_two",), rejecting=("multisig_one",)),
    _case("examples/family/contracts/FC03-multisig-threshold/karda/port.karda", case_id="fc03-karda-port", accepting=("multisig_two",), rejecting=("multisig_one",)),
    _case("examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard", case_id="fc03-pascard-port", accepting=("multisig_two",), rejecting=("multisig_one",)),
    # FC04. CABOL's reference spends its own 28-byte authority id.
    _case("examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas", case_id="fc04-adabasic-port", accepting=("mint_one",), rejecting=("mint_no_input", "mint_zero")),
    _case("examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol", case_id="fc04-cabol-ref", accepting=("mint_cabol_auth",), rejecting=("mint_no_input", "mint_zero")),
    _case("examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog", case_id="fc04-cardalog-port", note="cardalog compile: predicate authority_spent is not declared (CLOG-E2001)"),
    _case("examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda", case_id="fc04-karda-port", accepting=("mint_one",), rejecting=("mint_no_input", "mint_zero")),
    _case("examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard", case_id="fc04-pascard-port", accepting=("mint_one",), rejecting=("mint_no_input", "mint_zero")),
    # FC05.
    _case("examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas", case_id="fc05-adabasic-cancel", note=_FACTORY),
    _case("examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas", case_id="fc05-adabasic-claim", note=_FACTORY),
    _case("examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas", case_id="fc05-adabasic-port", accepting=("vault_family_claim", "vault_family_cancel"), rejecting=("vault_family_underpaid", "vault_family_early", "vault_family_wrong_signer")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol", case_id="fc05-cabol-ref", accepting=("vesting_claim", "vesting_at_deadline"), rejecting=("vesting_unsigned", "vesting_early")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog", case_id="fc05-cardalog-cancel", accepting=("vault_literal_cancel",), rejecting=("spending_empty",)),
    _case("examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog", case_id="fc05-cardalog-claim", accepting=("vault_literal_claim",), rejecting=("vault_literal_underpaid", "vault_literal_unsigned")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog", case_id="fc05-cardalog-dispatch", accepting=("vault_family_claim", "vault_family_cancel"), rejecting=("vault_family_underpaid", "vault_family_early", "vault_family_wrong_signer")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/karda/cancel.karda", case_id="fc05-karda-cancel", accepting=("vault_literal_cancel",), rejecting=("spending_empty",)),
    _case("examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda", case_id="fc05-karda-claim", accepting=("vault_literal_claim",), rejecting=("vault_literal_underpaid", "vault_literal_unsigned")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda", case_id="fc05-karda-port", accepting=("vault_family_claim", "vault_family_cancel"), rejecting=("vault_family_underpaid", "vault_family_early", "vault_family_wrong_signer")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/pascard/cancel.pascard", case_id="fc05-pascard-cancel", accepting=("vault_literal_cancel",), rejecting=("spending_empty",)),
    _case("examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard", case_id="fc05-pascard-claim", accepting=("vault_literal_claim",), rejecting=("vault_literal_underpaid", "vault_literal_unsigned")),
    _case("examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard", case_id="fc05-pascard-vault", accepting=("vault_family_claim", "vault_family_cancel"), rejecting=("vault_family_underpaid", "vault_family_early", "vault_family_wrong_signer")),
    # FC06.
    _case("examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas", case_id="fc06-adabasic-port", accepting=("htlc_family_claim", "htlc_family_refund"), rejecting=("htlc_family_bad_preimage", "htlc_family_refund_at")),
    _case("examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas", case_id="fc06-adabasic-refund", note=_FACTORY),
    _case("examples/family/contracts/FC06-htlc-hashlock/cabol/ref.cabol", case_id="fc06-cabol-ref", accepting=("htlc_cabol_claim", "htlc_cabol_refund"), rejecting=("htlc_cabol_bad", "htlc_cabol_unsigned", "htlc_cabol_refund_at")),
    _case("examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog", case_id="fc06-cardalog-claim", accepting=("htlc_bytes_open_sesame",), rejecting=("htlc_bytes_wrong",)),
    _case("examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog", case_id="fc06-cardalog-dispatch", accepting=("htlc_family_claim", "htlc_family_refund"), rejecting=("htlc_family_bad_preimage", "htlc_family_refund_at")),
    _case("examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog", case_id="fc06-cardalog-port", note="cardalog compile: predicate tx_redeemer_sha256 is not declared (CLOG-E2001)"),
    _case("examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog", case_id="fc06-cardalog-refund", accepting=("refund_seller_2000",), rejecting=("refund_seller_early",)),
    _case("examples/family/contracts/FC06-htlc-hashlock/karda/port.karda", case_id="fc06-karda-port", accepting=("htlc_family_claim", "htlc_family_refund"), rejecting=("htlc_family_bad_preimage", "htlc_family_refund_at")),
    _case("examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda", case_id="fc06-karda-refund", accepting=("refund_seller_2000",), rejecting=("refund_seller_early",)),
    _case("examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard", case_id="fc06-pascard-port", accepting=("htlc_family_claim", "htlc_family_refund"), rejecting=("htlc_family_bad_preimage", "htlc_family_refund_at")),
    # FC07.
    _case("examples/family/contracts/FC07-gift-simple/adabasic/port.abas", case_id="fc07-adabasic-port", accepting=("gift_locked",), rejecting=("gift_unsigned",)),
    _case("examples/family/contracts/FC07-gift-simple/cabol/ref.cabol", case_id="fc07-cabol-ref", accepting=("gift_locked",), rejecting=("gift_unsigned",)),
    _case("examples/family/contracts/FC07-gift-simple/cardalog/port.clog", case_id="fc07-cardalog-port", accepting=("gift_locked",), rejecting=("gift_unsigned",), profile="cardalog-source"),
    _case("examples/family/contracts/FC07-gift-simple/karda/port.karda", case_id="fc07-karda-port", accepting=("gift_locked",), rejecting=("gift_unsigned",)),
    _case("examples/family/contracts/FC07-gift-simple/pascard/port.pascard", case_id="fc07-pascard-port", accepting=("gift_locked",), rejecting=("gift_unsigned",)),
    # One REWARDING accept per language. The spending control is the same
    # transaction with a spending ScriptInfo. The other control breaks the
    # check that program actually performs.
    _case(
        "test/contracts/blaster_stake_credential_key_hash_accepts_theorem_test.cabol",
        case_id="rewarding-cabol",
        accepting=("reward_cabol",),
        rejecting=("reward_cabol_spending", "reward_cabol_other"),
    ),
    _case(
        "scripts/cost/programs/rewarding.pascard",
        case_id="rewarding-pascard",
        accepting=("reward_pascard",),
        rejecting=("reward_pascard_spending", "reward_pascard_other"),
    ),
    _case(
        "scripts/cost/programs/rewarding.abas",
        case_id="rewarding-adabasic",
        accepting=("reward_adabasic",),
        rejecting=("reward_adabasic_spending", "reward_adabasic_other"),
    ),
    _case(
        "scripts/cost/programs/rewarding.karda",
        case_id="rewarding-karda",
        accepting=("reward_signed",),
        rejecting=("reward_signed_spending", "reward_unsigned"),
    ),
    _case(
        "scripts/cost/programs/rewarding.clog",
        case_id="rewarding-cardalog",
        accepting=("reward_signed",),
        rejecting=("reward_signed_spending", "reward_unsigned"),
    ),
    # COBOL STRING/UNSTRING (user decision 2026-10-27): the one corpus
    # program on that lowering. It accepts a spending context with a datum
    # and rejects one without a datum (its LINKAGE reads D-DATUM).
    _case(
        "test/contracts/string_unstring_test.cabol",
        case_id="string-unstring-cabol",
        accepting=("fc00_byte",),
        rejecting=("spending_empty", "purpose_minting"),
    ),
)
