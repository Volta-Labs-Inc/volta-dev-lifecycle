"""Verification requirements for product, delivery and recorded results.

These checks never run commands from an issue or treat a proof plan as a proof.
"""
from __future__ import annotations

import hashlib
import json
import re


class InvalidVerification(ValueError):
    pass


LEVELS = ("Standard", "Enhanced", "Formal")
TAGS = {f"{level} / Other": level for level in LEVELS}
TAGS["Formal / Financial"] = "Formal"
FIELDS = ("Scope ID", "Required behavior", "Surface", "Automated proof", "Runtime proof",
          "Readback or evidence", "Verification", "Challenge", "Formal proof")
MONEY = re.compile(
    r"\b(?:amounts?|balances?|budgets?|cents?|costs?|credits?|currency|currencies|debits?|discounts?|"
    r"loans?|income|dividends?|principal|profits?|expenses?|fees?|financ(?:e|ial)|funding|interest|invoices?|money|monetary|payments?|payouts?|payroll|"
    r"prices?|pricing|refunds?|reserves?|revenue|salar(?:y|ies)|spend(?:ing)?|tax(?:es)?|vat|gst|hst|wages?|commissions?|deposits?|earnings?|royalties|pensions?|rates? of return)\b", re.I)
ARITHMETIC = re.compile(
    r"\b(?:calculat\w*|comput(?:e[sd]?|ing|ation\w*)|recalculat\w*|recomput\w*|"
    r"sum(?:s|med|ming)?|prorat\w*|round(?:s|ed|ing)?|deduct\w*|subtract\w*|"
    r"allocat(?:e[sd]?|ing)|apportion\w*|divid\w*|multipl(?:y|ies|ied)|split(?:s|ting)?|"
    r"reconcil(?:e[sd]?|ing)|minus|plus|convert(?:s|ed|ing)?|"
    r"add(?:s|ed|ing)? (?:the |a |an |[0-9.]+% )?(?:vat|gst|hst|tax|fee|surcharge|interest|discount)|"
    r"appl(?:y|ies|ied|ying) (?:the |a |an |[0-9.]+% )?(?:vat|gst|hst|tax|fee|interest|discount)|"
    r"derive[sd]?|totall?ing|aggregate[sd]?|recalculate[sd]?|appl(?:y|ies) a rate)\b|\d\s*%\s+of\b", re.I)


def required(value, where):
    if (not isinstance(value, str) or not value.strip().strip(" *._-`–—…") or
            re.fullmatch(r"(?:n/?a|none|tbd|todo|pending|unknown|pass(?:ed)?|skip(?:ped)?|fail(?:ed|ure)?|timeout|unverified|unavailable|not (?:checked|run|verified|tested|applicable)|\[.*\]|<.*>)",
                         value.strip().strip(" *`."), re.I)):
        raise InvalidVerification(f"{where} needs a concrete value")


def classify(tag, behavior, where):
    if tag not in TAGS:
        raise InvalidVerification(f"{where}: choose {', '.join(TAGS)}. Deterministic financial calculations require Formal / Financial")
    required(behavior, where)
    # Explicit classification is authoritative. Catch common contradictory descriptions too.
    action = re.sub(r"\b(?:previously|already|pre)[ -]?(?:calculated|computed|rounded)\b", "", behavior, flags=re.I)
    if tag != "Formal / Financial" and MONEY.search(behavior) and ARITHMETIC.search(action):
        raise InvalidVerification(f"{where}: apparent financial calculation. Use Formal / Financial or clarify the non-calculating behavior")
    return TAGS[tag]


def canonical(token):
    return re.sub(r"\d+", lambda m: str(int(m.group())), token.upper())


def product_rules(text):
    sections = re.split(r"(?im)^##[ \t]+Product requirements[ \t]*$", text)
    if len(sections) != 2:
        raise InvalidVerification("use one ## Product requirements section with a verification level on each SR")
    body = re.split(r"(?m)^#{1,2}[ \t]+", sections[1], maxsplit=1)[0]
    result = {}
    for block in re.split(r"(?m)^(?=[ \t]*[-*+][ \t]+)", body):
        if not block.strip():
            continue
        m = re.fullmatch(r"\s*[-*+]\s+\*\*(SR-\d+(?:\.\d+)*)\*\*\s+\[([^\]\n]+)\]\s+[-–—]\s+(.+)", block.strip(), re.S)
        if not m:
            raise InvalidVerification("tag each requirement, e.g. - **SR-01** [Standard / Other] - Show the saved title. Deterministic financial calculations require [Formal / Financial]")
        name, tag, behavior = m.groups()
        key = canonical(name)
        if key in result:
            raise InvalidVerification(f"{name}: duplicate product requirement")
        classify(tag, behavior, name)
        result[key] = tag
    if not result:
        raise InvalidVerification("no classified SR requirements. Run /scope")
    # An example can only be credited to the requirement it illustrates.
    links = {}
    examples = re.split(r"(?im)^##[ \t]+Acceptance examples[ \t]*$", text)
    if len(examples) > 2:
        raise InvalidVerification("use a single Acceptance examples section")
    if len(examples) == 2:
        section = re.split(r"(?m)^#{1,2}[ \t]+", examples[1], maxsplit=1)[0]
        for block in re.split(r"(?im)^(?=(?:###|[-*+])[ \t]+(?:\*\*)?AC-)", section):
            if not block.strip():
                continue
            m = re.match(r"^(?:###|[-*+])\s+(?:\*\*)?(AC-\d+(?:\.\d+)*)(?:\*\*)?\s+\((SR-\d+(?:\.\d+)*)\)", block.strip())
            if not m:
                raise InvalidVerification("link each example to a requirement, e.g. ### AC-01 (SR-01) - Open the saved order")
            ac, sr = map(canonical, m.groups())
            if ac in links or sr not in result:
                raise InvalidVerification(f"{ac}: duplicate example or unknown requirement {sr}")
            classify(result[sr], block.strip(), ac)
            links[ac] = sr
    return result, links


def cells(line):
    if not line.strip().startswith("|") or not line.rstrip().endswith("|"):
        raise InvalidVerification("use a pipe-delimited proof matrix with a leading and trailing pipe")
    return [v.strip() for v in re.split(r"(?<!\\)\|", line.strip()[1:-1])]


def proof_fields(value, where):
    values = {}
    for part in value.split(";"):
        key, sep, data = part.strip().partition("=")
        if not sep or key in values or key not in ("Property", "Assumptions", "Verifier", "Binding"):
            raise InvalidVerification(f"{where}: Formal proof needs Property=…; Assumptions=…; Verifier=…; Binding=…")
        required(data, f"{where} {key}")
        values[key] = data.strip()
    if len(values) != 4:
        raise InvalidVerification(f"{where}: incomplete Formal proof. Specify Property, Assumptions, Verifier and Binding")
    if len(values["Verifier"].split()) < 2:
        raise InvalidVerification(f"{where}: name the verifier and the proof target")
    return values


def delivery_rules(matrix, product, child):
    """Read only the actual table. Ignore references in neighboring prose and examples."""
    rules, links = product if product else ({}, {})
    lines = matrix.splitlines()
    starts = [i for i, line in enumerate(lines) if re.match(r"^\s*\|\s*Scope ID\s*\|", line, re.I)]
    if len(starts) != 1:
        raise InvalidVerification("use one Scope ID table under ## Requirement-to-proof matrix. Run /document")
    i = starts[0]
    header = cells(lines[i])
    if len(header) != len(set(header)) or not set(FIELDS).issubset(header):
        raise InvalidVerification("use the delivery template columns including Verification, Challenge and Formal proof")
    divider = cells(lines[i+1]) if i+1 < len(lines) else []
    if len(divider) != len(header) or not all(re.fullmatch(r":?-+:?", d) for d in divider):
        raise InvalidVerification("invalid proof matrix divider")
    plans = []
    seen = set()
    technical_tags = {}
    ended = False
    for line in lines[i+2:]:
        if not line.strip().startswith("|"):
            ended = True
            if re.search(r"(?i)^(?:SR|TR|AC)-[0-9].*\|", line.strip()):
                raise InvalidVerification("malformed matrix row, include a leading pipe")
            continue
        if ended:
            raise InvalidVerification("proof rows must form one uninterrupted table, remove blank lines or extra tables")
        data = cells(line)
        if len(data) != len(header):
            raise InvalidVerification("proof matrix row has the wrong cell count")
        row = dict(zip(header, data))
        where = row["Scope ID"]
        tag = row["Verification"]
        level = classify(tag, row["Required behavior"], where)
        for field in FIELDS[2:6]:
            required(row[field], f"{where} {field}")
        ids = [canonical(k.strip()) for k in where.split("/")]
        if where == "Regression":
            if tag != "Standard / Other":
                raise InvalidVerification("give enhanced or formal regression checks their own requirement ID")
            continue
        if not all(re.fullmatch(r"(?:SR|TR|AC)-\d+(?:\.\d+)*", key) for key in ids):
            raise InvalidVerification(f"{where}: use requirement IDs separated by /")
        requirements = [key for key in ids if not key.startswith("AC-")]
        if not requirements:
            raise InvalidVerification(f"{where}: include the corresponding SR or TR")
        if product:
            for example in (k for k in ids if k.startswith("AC-")):
                if links.get(example) not in requirements:
                    raise InvalidVerification(f"{where}: {example} must cite its approved SR from the product contract")
                seen.add(example)
        for key in requirements:
            if product is not None:
                if key not in rules or rules[key] != tag:
                    raise InvalidVerification(f"{where}: verification must match /scope ({rules.get(key, 'unknown SR')})")
            elif not key.startswith("TR-"):
                raise InvalidVerification(f"{where}: use TR identifiers for technical work without a product contract")
            elif technical_tags.setdefault(key, tag) != tag:
                raise InvalidVerification(f"{where}: use one verification level for each TR")
            seen.add(key)
        if level != "Standard":
            required(row["Challenge"], f"{where} Challenge")
        proof = proof_fields(row["Formal proof"], where) if level == "Formal" else {}
        plans.append(dict(row=len(plans)+1, scope=where, verification=tag, level=level, proof=proof))
    if not plans:
        raise InvalidVerification("no classified proof rows")
    if product and not child:
        missing = [k for k, tag in rules.items() if k not in seen and TAGS[tag] != "Standard"]
        missing.extend(ac for ac,sr in links.items() if ac not in seen and TAGS[rules[sr]] != "Standard")
        if missing:
            raise InvalidVerification("missing Enhanced or Formal proof rows for " + ", ".join(missing))
    return plans


def evidence_plan(repo, number, product, delivery, rows):
    identity = json.dumps([repo.lower(), number, product, delivery], ensure_ascii=False).encode()
    return {"plan": hashlib.sha256(identity).hexdigest(), "rows": rows, "evidence": "not checked"}


def validate_evidence(plan, revision, raw):
    """Validate the record, never execute it. Independent reruns are required."""
    if not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise InvalidVerification("supply the full candidate commit SHA with --revision")
    try:
        doc = json.loads(raw)
    except ValueError as e:
        raise InvalidVerification(f"invalid evidence JSON: {e}") from e
    if not isinstance(doc, dict) or doc.get("revision") != revision or doc.get("plan") != plan["plan"]:
        raise InvalidVerification("evidence is for a different contract or revision")
    records = doc.get("rows")
    if not isinstance(records, list) or len(records) != len(plan["rows"]):
        raise InvalidVerification("supply one evidence entry for each classified matrix row, in order")
    for row, record in zip(plan["rows"], records):
        name = row["scope"]
        if (not isinstance(record, dict) or record.get("scope") != name or
                record.get("status") != "passed" or record.get("level") != row["level"]):
            raise InvalidVerification(f"{name}: expected passing {row['level']} evidence")
        for key in ("test", "runtime"):
            required(record.get(key), f"{name} {key} evidence")
        if row["level"] != "Standard":
            required(record.get("challenge"), f"{name} challenge result")
        if row["level"] == "Formal":
            if record.get("verifier") != row["proof"]["Verifier"] or record.get("proof_status") != "verified":
                raise InvalidVerification(f"{name}: formal verification did not pass with the planned verifier")
            for key in ("proof_log", "binding", "negative_control"):
                required(record.get(key), f"{name} {key} evidence")
    plan.update(evidence="record checked", revision=revision)
