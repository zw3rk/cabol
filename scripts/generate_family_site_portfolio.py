#!/usr/bin/env python3
"""Rebuild docs/family-site/portfolio.html from tracked family sources.

Source of truth: examples/family/contracts/FC*/{cabol,pascard,adabasic,karda,cardalog}/
Do not hand-copy sample text into the HTML.
"""

from __future__ import annotations

import json
import re
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTRACTS_DIR = ROOT / "examples/family/contracts"
DEST = ROOT / "docs/family-site/portfolio.html"

LANGUAGES = [
    ("cabol", "CABOL", ".cabol"),
    ("pascard", "PasCard", ".pascard"),
    ("adabasic", "AdaBasic", ".abas"),
    ("karda", "Karda", ".karda"),
    ("cardalog", "CardaLog", ".clog"),
]

VARIANT_ORDER = [
    "claim",
    "refund",
    "cancel",
    "port",
    "ref",
]

NAMES = {
    "FC00-always-accept": "Always accept",
    "FC01-vesting": "Vesting",
    "FC02-hello-owner": "Hello owner",
    "FC03-multisig-threshold": "Multisig threshold",
    "FC04-nft-mint-one-shot": "One-shot NFT mint",
    "FC05-vault-claim-cancel": "Recovery vault",
    "FC06-htlc-hashlock": "HTLC / hashlock",
    "FC07-gift-simple": "Gift",
}

DESCRIPTIONS = {
    "FC00-always-accept": "A minimal validator that always succeeds. It is the smallest residual that still reads ScriptContext and still decides on chain.",
    "FC01-vesting": "A time-locked vesting validator. The beneficiary may claim after the deadline; the custodian has a separate refund path.",
    "FC02-hello-owner": "A greeting validator that accepts only the exact redeemer message “Hello, World!” when the owner also signed.",
    "FC03-multisig-threshold": "A bounded N-of-M authorization validator. It requires at least two of three authorized keys.",
    "FC04-nft-mint-one-shot": "A minting policy that consumes one authority reference exactly once and mints exactly one asset at quantity one.",
    "FC05-vault-claim-cancel": "A two-path vault. The beneficiary claims after a deadline and minimum payment; the custodian can cancel with a signature.",
    "FC06-htlc-hashlock": "A hashed timelock claim path. The buyer opens the lock with a SHA-256 preimage and a signature.",
    "FC07-gift-simple": "A simple gift validator. It releases the locked value only when the named beneficiary signed.",
}

CAVEATS = {
    "FC00-always-accept": "Always-accept is a residual that still binds ScriptContext and still runs the shared S-02 purpose gate. It is not an empty host fold.",
    "FC01-vesting": "Claim and refund are separate checked-in programs, not one redeemer-dispatched validator. The deadline is read from the spending datum.",
    "FC02-hello-owner": "Message equality and owner signature are both in one residual. Either conjunct failing rejects on chain.",
    "FC03-multisig-threshold": "The four residual programs have positive 2-of-3 and negative 1-of-3 portfolio observations. This is not full general N-of-M language completeness.",
    "FC04-nft-mint-one-shot": "The authority input uses the teaching DEF-011 encoding, not ledger TxInInfo/TxOutRef. Unrelated policies in the same transaction are skipped.",
    "FC05-vault-claim-cancel": "Claim and cancel are separate checked-in programs in all four languages. Source presence is not L4 public-example qualification.",
    "FC06-htlc-hashlock": "This is the claim path: sha256(preimage) must open the frozen hashlock and the buyer must have signed. Supplying the digest itself is a rejection vector.",
    "FC07-gift-simple": "One residual condition: beneficiary signature. Cross-language UPLC identity is still one backend lowering, not four independent compilers.",
}

C32_BLOCK = re.compile(
    r"<!-- C32-GENERATED-BEGIN -->.*?<!-- C32-GENERATED-END -->",
    re.S,
)


def strip_c32(text: str) -> str:
    return C32_BLOCK.sub("", text).strip()


def parse_spec(path: Path) -> dict:
    raw = strip_c32(path.read_text(encoding="utf-8")) if path.exists() else ""
    tier = "T?"
    purpose = "SPENDING"
    policy = ""
    m = re.search(r"\*\*Tier:\*\*\s*(\S+)", raw)
    if m:
        tier = m.group(1).rstrip("|").strip()
    m = re.search(r"\*\*Purpose:\*\*\s*(\S+)", raw)
    if m:
        purpose = m.group(1).rstrip("|").strip()
    m = re.search(r"## Policy\n+(.*?)(?:\n## |\Z)", raw, re.S)
    if m:
        policy = re.sub(r"\s+", " ", m.group(1)).strip()
        policy = policy.replace("**", "")
    return {"tier": tier, "purpose": purpose, "policy": policy}


def variant_label(stem: str) -> str:
    labels = {
        "claim": "Claim",
        "refund": "Refund",
        "cancel": "Cancel",
        "port": "Port",
        "ref": "CABOL ref",
        "port_signer_only": "Partial port",
    }
    return labels.get(stem, stem.replace("_", " ").title())


def variant_sort_key(stem: str) -> tuple[int, str]:
    try:
        return (VARIANT_ORDER.index(stem), stem)
    except ValueError:
        return (len(VARIANT_ORDER), stem)


def collect_language_files(contract_dir: Path, folder: str, suffix: str) -> list[dict]:
    lang_dir = contract_dir / folder
    if not lang_dir.is_dir():
        return []
    files = [
        p
        for p in lang_dir.iterdir()
        if p.is_file() and p.suffix == suffix and not p.name.startswith(".")
    ]
    files.sort(key=lambda p: variant_sort_key(p.stem))
    out = []
    for path in files:
        rel = path.relative_to(ROOT).as_posix()
        code = path.read_text(encoding="utf-8")
        if not code.endswith("\n"):
            code += "\n"
        out.append({"label": variant_label(path.stem), "path": rel, "code": code})
    return out


def classify_status(languages: dict) -> str:
    fe_keys = ["pascard", "adabasic", "karda", "cardalog"]
    present = []
    partial = False
    for key in fe_keys:
        variants = languages.get(key) or []
        real = [v for v in variants if "NOT-APPLICABLE" not in v["path"]]
        if not real:
            present.append(False)
            continue
        present.append(True)
        if any("partial" in v["path"] or "signer_only" in v["path"] for v in real) and len(real) == 1:
            partial = True
    if not any(present):
        return "missing"
    if not all(present) or partial:
        return "partial"
    return "ported"


def load_contracts() -> tuple[list[dict], int]:
    slugs = sorted(
        p.name
        for p in CONTRACTS_DIR.iterdir()
        if p.is_dir() and re.match(r"FC\d{2}-", p.name)
    )
    contracts = []
    source_files = 0
    for slug in slugs:
        contract_dir = CONTRACTS_DIR / slug
        spec = parse_spec(contract_dir / "SPEC.md")
        languages = {}
        for folder, _label, suffix in LANGUAGES:
            variants = collect_language_files(contract_dir, folder, suffix)
            languages[folder] = variants
            source_files += len(variants)
        fc_id = slug.split("-", 1)[0]
        status = classify_status(languages)
        contracts.append(
            {
                "id": fc_id,
                "slug": slug,
                "name": NAMES.get(slug, slug),
                "tier": spec["tier"],
                "purpose": spec["purpose"],
                "status": status,
                "description": DESCRIPTIONS.get(slug, ""),
                "policy": spec["policy"] or DESCRIPTIONS.get(slug, ""),
                "caveat": CAVEATS.get(slug, "Tracked source snapshot. Not an L4 public-example receipt."),
                "languages": languages,
            }
        )
    return contracts, source_files


def js_string(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def emit_contracts_js(contracts: list[dict]) -> str:
    # Pretty enough to diff; exact file bytes live in the JSON strings.
    return json.dumps(contracts, ensure_ascii=False, indent=2)


SCRIPT_TAIL = r'''
    const languageNames = %s;

    const list = document.getElementById("contract-list");
    const emptyState = document.getElementById("empty-state");
    const search = document.getElementById("contract-search");
    let activeFilter = "all";
    const defaultLanguage = "cabol";

    function make(tag, className, text) {
      const element = document.createElement(tag);
      if (className) element.className = className;
      if (text !== undefined) element.textContent = text;
      return element;
    }

    function renderSource(card, language, variantIndex) {
      const panel = card.querySelector(".source-panel");
      const variants = card.contract.languages[language] || [];
      const variant = variants[variantIndex] || variants[0];
      card.activeLanguage = language;
      card.activeVariant = variantIndex;

      card.querySelectorAll(".language-tab").forEach((tab) => {
        const selected = tab.dataset.language === language;
        tab.setAttribute("aria-selected", String(selected));
        tab.tabIndex = selected ? 0 : -1;
      });

      panel.replaceChildren();
      if (!variant) {
        panel.append(make("p", "source-note", "No tracked source for this surface."));
        return;
      }

      const toolbar = make("div", "source-toolbar");
      const variantsWrap = make("div", "variant-tabs");
      variants.forEach((item, index) => {
        const button = make("button", "variant-button", item.label);
        button.type = "button";
        button.setAttribute("aria-pressed", String(index === variantIndex));
        button.addEventListener("click", () => renderSource(card, language, index));
        variantsWrap.append(button);
      });

      const copy = make("button", "copy-button", "Copy source");
      copy.type = "button";
      copy.addEventListener("click", async () => {
        try {
          await navigator.clipboard.writeText(variant.code);
          copy.textContent = "Copied";
          window.setTimeout(() => { copy.textContent = "Copy source"; }, 1400);
        } catch (_) {
          copy.textContent = "Copy unavailable";
        }
      });

      toolbar.append(variantsWrap, copy);
      const path = make("span", "source-path", variant.path);
      path.title = variant.path;
      const frame = make("div", "source-frame");
      const pre = document.createElement("pre");
      const code = document.createElement("code");
      code.className = `language-${language}`;
      code.textContent = variant.code;
      pre.append(code);
      frame.append(pre);
      const lines = variant.code.endsWith("\n")
        ? variant.code.slice(0, -1).split("\n").length
        : variant.code.split("\n").length;
      const note = make(
        "p",
        "source-note",
        `${lines} line${lines === 1 ? "" : "s"} · exact tracked file bytes · ${variant.path}`
      );
      panel.append(toolbar, path, frame, note);
    }

    function buildCard(contract, index) {
      const card = make("article", "contract-card");
      card.id = contract.slug;
      card.dataset.status = contract.status;
      card.dataset.search = `${contract.id} ${contract.name} ${contract.description} ${contract.policy} ${contract.purpose}`.toLowerCase();
      card.contract = contract;
      card.style.animationDelay = `${index * 35}ms`;

      const summary = make("div", "contract-summary");
      const copy = document.createElement("div");
      copy.append(make("span", "contract-id", contract.id), make("h2", "", contract.name), make("p", "", contract.description));
      const meta = make("div", "contract-meta");
      [contract.tier, contract.purpose, "5 surfaces"].forEach((value) => meta.append(make("span", "meta-chip", value)));
      copy.append(meta);
      const labels = { ported: "Five ports", partial: "Partial policy", missing: "No ports" };
      summary.append(copy, make("span", `coverage-badge ${contract.status}`, labels[contract.status]));

      const policy = make("div", "policy-line");
      const policyStrong = make("strong", "", "Policy: ");
      policy.append(policyStrong, document.createTextNode(contract.policy), document.createElement("br"));
      const caveatStrong = make("strong", "", "Current boundary: ");
      policy.append(caveatStrong, document.createTextNode(contract.caveat));

      const tabs = make("div", "language-tabs");
      tabs.setAttribute("role", "tablist");
      tabs.setAttribute("aria-label", `${contract.name} language`);
      Object.entries(languageNames).forEach(([key, label], tabIndex) => {
        const tab = make("button", "language-tab", label);
        tab.type = "button";
        tab.dataset.language = key;
        tab.setAttribute("role", "tab");
        tab.setAttribute("aria-selected", String(tabIndex === 0));
        tab.tabIndex = tabIndex === 0 ? 0 : -1;
        tab.addEventListener("click", () => renderSource(card, key, 0));
        tab.addEventListener("keydown", (event) => {
          const allTabs = [...tabs.querySelectorAll(".language-tab")];
          const current = allTabs.indexOf(event.currentTarget);
          let next = current;
          if (event.key === "ArrowRight") next = (current + 1) %% allTabs.length;
          else if (event.key === "ArrowLeft") next = (current - 1 + allTabs.length) %% allTabs.length;
          else if (event.key === "Home") next = 0;
          else if (event.key === "End") next = allTabs.length - 1;
          else return;
          event.preventDefault();
          allTabs[next].focus();
          allTabs[next].click();
        });
        tabs.append(tab);
      });

      const panel = make("div", "source-panel");
      panel.setAttribute("role", "tabpanel");
      card.append(summary, policy, tabs, panel);
      renderSource(card, defaultLanguage, 0);
      return card;
    }

    function applyFilters() {
      const query = search.value.trim().toLowerCase();
      let visible = 0;
      document.querySelectorAll(".contract-card").forEach((card) => {
        const statusMatches = activeFilter === "all" || card.dataset.status === activeFilter;
        const queryMatches = !query || card.dataset.search.includes(query);
        card.hidden = !(statusMatches && queryMatches);
        if (!card.hidden) visible += 1;
      });
      emptyState.style.display = visible ? "none" : "block";
    }

    contracts.forEach((contract, index) => list.append(buildCard(contract, index)));
    search.addEventListener("input", applyFilters);
    document.querySelectorAll(".filter-button").forEach((button) => {
      button.addEventListener("click", () => {
        activeFilter = button.dataset.filter;
        document.querySelectorAll(".filter-button").forEach((candidate) => {
          candidate.setAttribute("aria-pressed", String(candidate === button));
        });
        applyFilters();
      });
    });
'''


def coverage_strip(contracts: list[dict], source_files: int) -> str:
    n = len(contracts)
    ported = sum(1 for c in contracts if c["status"] == "ported")
    partial = sum(1 for c in contracts if c["status"] == "partial")
    missing = sum(1 for c in contracts if c["status"] == "missing")
    return f"""<div class="coverage-strip">
        <div class="coverage-stat"><strong>{n}</strong><span>canonical contract families, FC00 through FC07</span></div>
        <div class="coverage-stat"><strong>{ported} / {n}</strong><span>families with a checked-in CABOL seed and four frontend ports</span></div>
        <div class="coverage-stat"><strong>{source_files}</strong><span>tracked sample files embedded from the repository, byte for byte</span></div>
        <div class="coverage-stat"><strong>{partial} / {n}</strong><span>partial policy ports; {missing} / {n} missing frontend ports</span></div>
      </div>"""


def rewrite_html(html: str, contracts: list[dict], source_files: int, today: str) -> str:
    html = html.replace(
        "Compare the checked-in PasCard, AdaBasic, Karda, and CardaLog source for the FC00–FC07 contract corpus.",
        "Compare the checked-in CABOL, PasCard, AdaBasic, Karda, and CardaLog source for the FC00–FC07 contract corpus.",
    )
    html = html.replace(
        "Four syntax surfaces · one contract corpus",
        "Five syntax surfaces · one contract corpus",
    )
    html = html.replace(
        "Compare the contracts, line by line.",
        "Compare the samples, line by line.",
    )
    html = html.replace(
        "Switch between PasCard, AdaBasic, Karda, and CardaLog. The panels reproduce the tracked FC00–FC07 family sources, including honest partial and not-applicable states.",
        "Switch between CABOL, PasCard, AdaBasic, Karda, and CardaLog. The panels reproduce the tracked FC00–FC07 family sources, byte for byte.",
    )
    html = re.sub(
        r'<strong>Repository snapshot · [^<]+</strong>',
        f"<strong>Repository snapshot · {today}</strong>",
        html,
    )
    html = html.replace(
        "grid-template-columns: repeat(4, 1fr);",
        "grid-template-columns: repeat(5, 1fr);",
    )
    strip_start = html.find('<div class="coverage-strip">')
    honesty_start = html.find('<p class="honesty-note">')
    if strip_start < 0 or honesty_start < 0:
        raise SystemExit("portfolio.html is missing the coverage strip or honesty note")
    html = (
        html[:strip_start]
        + coverage_strip(contracts, source_files)
        + "\n      "
        + html[honesty_start:]
    )
    honesty_start = html.find('<p class="honesty-note">')
    honesty_end = html.find("</p>", honesty_start) + len("</p>")
    html = (
        html[:honesty_start]
        + '<p class="honesty-note"><strong>Coverage is not qualification.</strong> '
        "Every FC00–FC07 family now has a CABOL seed and four frontend ports in-tree. "
        "This page compares human source. It does not claim that a source has passed "
        "the stricter L4 public-example receipt gate.</p>"
        + html[honesty_end:]
    )
    html = html.replace(
        '<button class="filter-button" type="button" data-filter="ported" aria-pressed="false">Four ports</button>',
        '<button class="filter-button" type="button" data-filter="ported" aria-pressed="false">Five ports</button>',
    )
    html = html.replace(
        "“Four ports” means a language-shaped source exists for all four frontends.",
        "“Five ports” means a CABOL seed and four frontend sources exist.",
    )

    language_names = {folder: label for folder, label, _ in LANGUAGES}
    contracts_js = emit_contracts_js(contracts)
    script = (
        "  <script>\n"
        "    const contracts = "
        + contracts_js
        + ";\n"
        + (SCRIPT_TAIL % json.dumps(language_names, ensure_ascii=False))
        + "  </script>\n"
    )
    script_start = html.find("  <script>")
    script_end = html.rfind("</script>")
    if script_start < 0 or script_end < 0:
        raise SystemExit("portfolio.html is missing the data script block")
    script_end += len("</script>\n")
    if not html[:script_end].endswith("</script>\n"):
        script_end = html.rfind("</script>") + len("</script>")
        script = script.rstrip("\n")
    html = html[:script_start] + script + html[script_end:]
    return html


def main() -> int:
    contracts, source_files = load_contracts()
    if not contracts:
        raise SystemExit("no family contracts found")
    html = DEST.read_text(encoding="utf-8")
    new_html = rewrite_html(html, contracts, source_files, date.today().isoformat())
    DEST.write_text(new_html, encoding="utf-8")
    ported = sum(1 for c in contracts if c["status"] == "ported")
    print(
        f"wrote {DEST.relative_to(ROOT)}: {len(contracts)} contracts, "
        f"{source_files} samples, {ported}/{len(contracts)} five-port families"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
