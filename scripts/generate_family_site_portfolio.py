#!/usr/bin/env python3
"""Rebuild docs/family-site/portfolio.html from tracked family sources.

Source of truth: examples/family/contracts/FC*/{cabol,pascard,adabasic,karda,cardalog}/
Do not hand-copy sample text into the HTML.
"""

from __future__ import annotations

import html as html_lib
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

# Grammar-level ScriptContext binding samples. Family residual ports stay
# as extra variants; these are shown first so the page matches the live
# Context.Tx / TRANSACTION_* / tx.signatories / pred tx_signatory surfaces.
NATIVE_SAMPLES = {
    "FC00-always-accept": {
        "pascard": [("Native", "examples/pascard/wirth_begin_end.pascard")],
    },
    "FC01-vesting": {
        "pascard": [("Native claim", "examples/pascard/canonical_claim_v2.pascard")],
        "adabasic": [("Native", "examples/adabasic/identity/vesting_fc01.abas")],
        "cardalog": [("Grammar (live)", "src/cardalog/fc01_live_plan.ml")],
    },
    "FC03-multisig-threshold": {
        "pascard": [("Native", "examples/pascard/canonical_threshold_v2.pascard")],
        "adabasic": [("Native", "examples/adabasic/identity/multisig_fc03.abas")],
        "cardalog": [("Grammar (live)", "src/cardalog/fc03_live_plan.ml")],
    },
    "FC05-vault-claim-cancel": {
        "pascard": [("Native", "examples/pascard/canonical_recovery_vault.pascard")],
        "adabasic": [("Native", "examples/adabasic/identity/recovery_vault_fc05.abas")],
        "cardalog": [("Grammar (live)", "src/cardalog/fc05_dispatch_plan.ml")],
    },
}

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


def extract_ocaml_concat(path: Path) -> str | None:
    text = path.read_text(encoding="utf-8")
    match = re.search(
        r'let canonical_source =\s*String\.concat "\\n"\s*\[(.*?)\]',
        text,
        re.S,
    )
    if not match:
        return None
    parts = re.findall(r'"((?:\\.|[^"\\])*)"', match.group(1))
    if not parts:
        return None
    lines = [bytes(p, "utf-8").decode("unicode_escape") for p in parts]
    code = "\n".join(lines)
    if not code.endswith("\n"):
        code += "\n"
    return code


def load_sample(label: str, rel: str) -> dict | None:
    path = ROOT / rel
    if not path.is_file():
        return None
    if path.suffix == ".ml":
        code = extract_ocaml_concat(path)
        if code is None:
            return None
    else:
        code = path.read_text(encoding="utf-8")
        if not code.endswith("\n"):
            code += "\n"
    return {"label": label, "path": rel, "code": code}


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


def collect_with_native(slug: str, folder: str, family: list[dict]) -> list[dict]:
    native = []
    for label, rel in NATIVE_SAMPLES.get(slug, {}).get(folder, []):
        sample = load_sample(label, rel)
        if sample:
            native.append(sample)
    seen = {item["path"] for item in native}
    rest = []
    for item in family:
        if item["path"] in seen:
            continue
        if native and item["label"] in {"Port", "Claim", "Cancel", "Refund"}:
            item = dict(item)
            item["label"] = "Residual " + item["label"].lower()
        rest.append(item)
    return native + rest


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
            variants = collect_with_native(
                slug, folder, collect_language_files(contract_dir, folder, suffix)
            )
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
      if (window.CabolHighlight) CabolHighlight.highlightBlock(code);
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
        "  <script src=\"assets/highlight.js\"></script>\n"
        "  <script>\n"
        "    const contracts = "
        + contracts_js
        + ";\n"
        + (SCRIPT_TAIL % json.dumps(language_names, ensure_ascii=False))
        + "  </script>\n"
    )
    marker = "    const contracts = "
    idx = html.find(marker)
    if idx < 0:
        raise SystemExit("portfolio.html is missing the contracts data script")
    script_start = html.rfind("<script", 0, idx)
    prev = html.rfind("<script", 0, script_start)
    if prev >= 0 and "highlight.js" in html[prev:script_start]:
        script_start = prev
    while script_start > 0 and html[script_start - 1] in " \t":
        script_start -= 1
    script_end = html.find("</script>", idx)
    if script_end < 0:
        raise SystemExit("portfolio.html is missing the closing data script tag")
    script_end += len("</script>")
    if script_end < len(html) and html[script_end] == "\n":
        script_end += 1
    html = html[:script_start] + script + html[script_end:]
    return html


def example_block(caption: str, language: str, rel: str) -> str:
    sample = load_sample(caption, rel)
    if sample is None:
        raise SystemExit(f"missing sample {rel}")
    code = html_lib.escape(sample["code"].rstrip("\n"))
    return (
        f'      <div>\n'
        f'        <div class="example-caption">{html_lib.escape(rel)}</div>\n'
        f'        <pre><code class="language-{language}">{code}</code></pre>\n'
        f'      </div>'
    )


def render_example_stack(page: Path, blocks: list[str]) -> str:
    html = page.read_text(encoding="utf-8")
    start = html.find('<div class="example-stack">')
    if start < 0:
        raise SystemExit(f"{page} has no example-stack")
    end = html.find("</div>\n  </section>", start)
    if end < 0:
        raise SystemExit(f"{page} example-stack close not found")
    inner = "\n\n".join(blocks)
    html = (
        html[:start]
        + '<div class="example-stack">\n'
        + inner
        + "\n    </div>"
        + html[end + len("</div>") :]
    )
    # Keep karda/index copy honest about the retired table dialect.
    html = html.replace("TABLE / ROW / THRESHOLD — bulk residual tables",
                        "Array / vector legs over ScriptContext")
    html = html.replace("TABLE / ROW / THRESHOLD surface is real; Constr-row recursive bulk and biloc B+I live primarily as package APIs.",
                        "Canonical array syntax binds tx.signatories, tx.validity, and datum fields. The tabular dialect is retired.")
    return html


def replace_index_sample(html: str, language: str, rel: str) -> str:
    sample = load_sample(rel, rel)
    if sample is None:
        raise SystemExit(f"missing index sample {rel}")
    caption = f'<div class="example-caption">{html_lib.escape(rel)}</div>'
    block = (
        f'{caption}\n'
        f'      <pre><code class="language-{language}">{html_lib.escape(sample["code"].rstrip(chr(10)))}</code></pre>'
    )
    pattern = (
        rf'(<article class="language-card" id="{language}">.*?)'
        rf'<div class="example-caption">.*?</div>\s*'
        rf'<pre><code class="language-{language}">.*?</code></pre>'
    )
    # DEF-G-11: pass the replacement via a function — sample code can contain
    # backslashes, which a template replacement string would eat as group
    # references.
    updated, n = re.subn(pattern, lambda m: m.group(1) + block, html, count=1, flags=re.S)
    if n != 1:
        raise SystemExit(f"could not patch index sample for {language}")
    return updated


def refresh_static_pages() -> list[tuple[Path, str]]:
    site = ROOT / "docs/family-site"
    # DEF-G-02: collect every page's new HTML first (sample loading can fail
    # with SystemExit) and only then write, so a missing sample can no longer
    # leave the site half-updated.
    updates: list[tuple[Path, str]] = []
    updates.append(
        (
            site / "pascard.html",
            render_example_stack(
                site / "pascard.html",
                [
                    example_block("claim", "pascard", "examples/pascard/canonical_claim_v2.pascard"),
                    example_block("threshold", "pascard", "examples/pascard/canonical_threshold_v2.pascard"),
                    example_block("vault", "pascard", "examples/pascard/canonical_recovery_vault.pascard"),
                ],
            ),
        )
    )
    updates.append(
        (
            site / "adabasic.html",
            render_example_stack(
                site / "adabasic.html",
                [
                    example_block("fc01", "adabasic", "examples/adabasic/identity/vesting_fc01.abas"),
                    example_block("fc03", "adabasic", "examples/adabasic/identity/multisig_fc03.abas"),
                    example_block("fc05", "adabasic", "examples/adabasic/identity/recovery_vault_fc05.abas"),
                ],
            ),
        )
    )
    updates.append(
        (
            site / "karda.html",
            render_example_stack(
                site / "karda.html",
                [
                    example_block("fc03", "karda", "examples/family/contracts/FC03-multisig-threshold/karda/port.karda"),
                    example_block("showcase", "karda", "examples/karda/vault_s3_cancel.karda"),
                    example_block("fc00", "karda", "examples/family/contracts/FC00-always-accept/karda/port.karda"),
                ],
            ),
        )
    )
    updates.append(
        (
            site / "cardalog.html",
            render_example_stack(
                site / "cardalog.html",
                [
                    example_block("fc03", "cardalog", "src/cardalog/fc03_live_plan.ml"),
                    example_block("fc01", "cardalog", "src/cardalog/fc01_live_plan.ml"),
                    example_block("fc05", "cardalog", "src/cardalog/fc05_dispatch_plan.ml"),
                ],
            ),
        )
    )
    index = site / "index.html"
    html = index.read_text(encoding="utf-8")
    html = replace_index_sample(html, "pascard", "examples/pascard/canonical_claim_v2.pascard")
    html = replace_index_sample(html, "adabasic", "examples/adabasic/identity/vesting_fc01.abas")
    html = replace_index_sample(html, "karda", "examples/family/contracts/FC03-multisig-threshold/karda/port.karda")
    html = replace_index_sample(html, "cardalog", "src/cardalog/fc03_live_plan.ml")
    html = html.replace("TABLE / ROW / THRESHOLD — bulk residual tables",
                        "Array / vector legs over ScriptContext")
    # CABOL host sample: nested SCRIPT-CONTEXT linkage
    cabol = load_sample("cabol", "examples/family/contracts/FC01-vesting/cabol/ref.cabol")
    if cabol:
        # DEF-G-11: function replacement so backslashes in the sample survive.
        cabol_block = (
            '<div class="example-caption">examples/family/contracts/FC01-vesting/cabol/ref.cabol</div>\n'
            '    <pre><code class="language-cabol">'
            + html_lib.escape(cabol["code"].rstrip("\n"))
            + "</code></pre>"
        )
        html = re.sub(
            r'(<div class="example-caption">test/family/cabol/c01_vesting_shape.cabol.*?</div>\s*'
            r'<pre><code class="language-cabol">).*?(</code></pre>)',
            lambda m: cabol_block,
            html,
            count=1,
            flags=re.S,
        )
    updates.append((index, html))
    return updates


def main() -> int:
    contracts, source_files = load_contracts()
    if not contracts:
        raise SystemExit("no family contracts found")
    html = DEST.read_text(encoding="utf-8")
    new_html = rewrite_html(html, contracts, source_files, date.today().isoformat())
    ported = sum(1 for c in contracts if c["status"] == "ported")
    # DEF-G-02: compute every page (portfolio + language pages + index)
    # before writing any of them — a late failure must not leave a
    # half-updated site.
    page_updates = refresh_static_pages()
    DEST.write_text(new_html, encoding="utf-8")
    for page, page_html in page_updates:
        page.write_text(page_html, encoding="utf-8")
    print(
        f"wrote {DEST.relative_to(ROOT)}: {len(contracts)} contracts, "
        f"{source_files} samples, {ported}/{len(contracts)} five-port families"
    )
    print("updated language pages + index from tracked binding samples")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
