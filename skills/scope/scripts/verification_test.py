"""Offline behavior tests for tagged requirements and recorded results."""
import json
import unittest
from pathlib import Path

import contract
import verification as v

REFERENCE = (Path(__file__).resolve().parents[1] / "references" / "verification.md").read_text()
PRODUCT, DELIVERY = [block.split("```")[0] for block in REFERENCE.split("```markdown\n")[1:]]
RESULT = json.loads(REFERENCE.split("```json\n")[1].split("```")[0])
REVISION = "a" * 40


def plan(product=PRODUCT, delivery=DELIVERY, child=False):
    section = contract.Section("product", {}, (0, 0), product) if product else None
    rows = contract.verification_plan(section, delivery, child)
    return v.evidence_plan("org/app", 42, product, delivery, rows)


class Levels(unittest.TestCase):
    def test_reference(self):
        self.assertEqual([r["level"] for r in plan()["rows"]], list(v.LEVELS))

    def test_missing_unknown_duplicate(self):
        for change in ["", "[standard]", "[Basic / Other]", "[Formal]", "[Standard / Financial]"]:
            with self.subTest(change=change), self.assertRaises(v.InvalidVerification):
                plan(PRODUCT.replace("[Standard / Other]", change))
        with self.assertRaises(v.InvalidVerification):
            plan(PRODUCT.replace("SR-02", "SR-1"))

    def test_financial_minimum(self):
        for tag in ["Standard / Financial", "Enhanced / Financial", "Standard / Other",
                    "Enhanced / Other", "Formal / Other"]:
            with self.subTest(tag=tag), self.assertRaises(v.InvalidVerification):
                plan(PRODUCT.replace("Formal / Financial", tag), DELIVERY.replace("Formal / Financial", tag))

    def test_no_keyword_only_gate(self):
        with self.assertRaises(v.InvalidVerification):
            v.product_rules(PRODUCT.replace("[Formal / Financial]", "[Enhanced / Financial]").replace(
                "Calculate the balance", "Apply rule seven"))
        v.product_rules(PRODUCT.replace("saved invoice number", "stored price"))

    def test_matrix_required(self):
        for text in ["", "```markdown\n"+DELIVERY+"```", DELIVERY+DELIVERY,
                     DELIVERY.replace("Verification", "Other"), DELIVERY.replace("SR-03", "SR-10"),
                     DELIVERY.replace("SR-03 / AC-02", "AC-02")]:
            with self.subTest(text=text), self.assertRaises(v.InvalidVerification):
                plan(delivery=text)

    def test_missing_stronger_rows(self):
        subset = "\n".join(s for s in DELIVERY.splitlines() if "SR-03" not in s)
        with self.assertRaises(v.InvalidVerification):
            plan(delivery=subset)
        self.assertEqual(len(plan(delivery=subset, child=True)["rows"]), 2)

    def test_mixed_levels_and_epic(self):
        for value in ["Standard / Other", "Formal / Other", "Enhanced / Other"]:
            with self.assertRaises(v.InvalidVerification):
                plan(delivery=DELIVERY.replace("Formal / Financial", value), child=True)
        with self.assertRaises(v.InvalidVerification):
            plan(delivery=DELIVERY.replace("SR-01 / AC-01", "SR-01 / SR-02"))

    def test_nonfinancial_formal(self):
        plan(PRODUCT.replace("Formal / Financial","Formal / Other").replace("Calculate the balance in cents as the invoice amount less signed payments.","Enforce permission separation."),
             DELIVERY.replace("Formal / Financial","Formal / Other").replace("Calculate balance","Enforce permission separation"))

    def test_technical(self):
        technical = DELIVERY.replace("SR-", "TR-")
        plan(None, technical)
        with self.assertRaises(v.InvalidVerification):
            plan(None, technical.replace("Formal / Financial", "Standard / Other"))

    def test_disconnected_rows(self):
        with self.assertRaises(v.InvalidVerification):
            plan(None, DELIVERY.replace("SR-", "TR-").replace("| TR-03", "\n| TR-03"))
        with self.assertRaises(v.InvalidVerification):
            plan(None, DELIVERY.replace("SR-", "TR-").replace("TR-02", "TR-01"))

    def test_linked_examples(self):
        with self.assertRaises(v.InvalidVerification):
            plan(delivery=DELIVERY.replace("AC-01", "AC-02"))
        with self.assertRaises(v.InvalidVerification):
            plan(PRODUCT.replace("Opening a saved invoice shows its original number.", "Add 5% VAT."))

    def test_display_and_arithmetic(self):
        v.product_rules(PRODUCT.replace("saved invoice number", "stored VAT label"))
        v.product_rules(PRODUCT.replace("saved invoice number", "previously calculated invoice total"))
        for rule in ["Add VAT", "Apply 5% VAT", "Calculate tax", "Reconcile payments"]:
            with self.subTest(rule=rule), self.assertRaises(v.InvalidVerification):
                v.product_rules(PRODUCT.replace("Show the saved invoice number", rule))

    def test_proof_fields_and_challenges(self):
        for old, new in [("Property=balance", "Missing=balance"), ("Binding=regenerate", "Property=regenerate"),
                         ("distinct eligible payment IDs and integer cents","TBD"),
                         ("dafny verify Balance.dfy","Dafny"),("Generate reordered retries and duplicate IDs","—"),
                         ("Generate signed inputs, missing amounts and one-cent overpayments",""),
                         ("balance tests","N/A"), ("distinct eligible payment IDs and integer cents","…")]:
            with self.subTest(field=old), self.assertRaises(v.InvalidVerification):
                plan(delivery=DELIVERY.replace(old,new))


class Evidence(unittest.TestCase):
    def setUp(self):
        self.plan = plan()
        self.doc = dict(RESULT, revision=REVISION, plan=self.plan["plan"])
        self.doc = json.loads(json.dumps(self.doc))

    def test_valid_record(self):
        self.assertEqual(self.plan["evidence"],"not checked")
        v.validate_evidence(self.plan, REVISION, json.dumps(self.doc))
        self.assertEqual(self.plan["evidence"],"record checked")

    def test_wrong_revision_or_text(self):
        for revision in ["abc", "b"*40]:
            with self.assertRaises(v.InvalidVerification):
                v.validate_evidence(self.plan, revision, json.dumps(self.doc))
        for changed in [plan(PRODUCT+"new"), plan(delivery=DELIVERY+"new")]:
            with self.assertRaises(v.InvalidVerification):
                v.validate_evidence(changed, REVISION, json.dumps(self.doc))

    def test_incomplete_record(self):
        for i,row in enumerate(self.doc["rows"]):
            for field in row:
                bad=json.loads(json.dumps(self.doc))
                del bad["rows"][i][field]
                with self.subTest(row=i,field=field), self.assertRaises(v.InvalidVerification):
                    v.validate_evidence(self.plan, REVISION, json.dumps(bad))

    def test_failed_unproved_swapped_invalid(self):
        for field,value in [("status","failed"),("proof_status","timeout"),("level","Standard"),
                            ("verifier","other"),("binding","TBD"),("negative_control",""),
                            ("binding","not checked"),("proof_log","not verified"),("test","\n")]:
            bad=json.loads(json.dumps(self.doc))
            bad["rows"][-1][field]=value
            with self.subTest(field=field), self.assertRaises(v.InvalidVerification):
                v.validate_evidence(self.plan, REVISION, json.dumps(bad))
        self.doc["rows"].reverse()
        for raw in [json.dumps(self.doc), "[]", "bad", "{}"]:
            with self.assertRaises(v.InvalidVerification):
                v.validate_evidence(self.plan, REVISION, raw)


if __name__ == "__main__":
    unittest.main()
