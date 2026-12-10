import json
import unittest

from audit import message_batch_auditor as auditor

GOOD = {
    "queue": {"visibility_seconds": 30, "retention_seconds": 3600,
              "dlq": True, "dlq_delivery_count": 5},
    "consumer": {"function_timeout_seconds": 25, "batch_size": 10},
    "messages": [
        {"id": "m-1", "bytes": 512, "idempotency_key": "order-1001"},
        {"id": "m-2", "bytes": 1024, "idempotency_key": "order-1002"},
    ],
}


def good():
    return json.loads(json.dumps(GOOD))


class TestHandle(unittest.TestCase):
    def test_invalid_json(self):
        self.assertEqual(auditor.handle("{nope")["error"], "invalid JSON")

    def test_non_object(self):
        self.assertEqual(auditor.handle("[1]")["error"], "document must be a JSON object")

    def test_good_passes(self):
        out = auditor.handle(json.dumps(GOOD))
        self.assertTrue(out["ok"])
        self.assertEqual(out["verdict"], "pass")
        self.assertEqual(out["findings"], [])


class TestQueue(unittest.TestCase):
    def test_no_dlq(self):
        c = good()
        c["queue"]["dlq"] = False
        self.assertTrue(any("dead-letter" in f for f in auditor.audit_config(c)))

    def test_delivery_count_bounds(self):
        c = good()
        c["queue"]["dlq_delivery_count"] = 50
        self.assertTrue(any("dlq_delivery_count" in f for f in auditor.audit_config(c)))

    def test_short_retention(self):
        c = good()
        c["queue"]["retention_seconds"] = 10
        self.assertTrue(any("retention_seconds" in f for f in auditor.audit_config(c)))

    def test_bad_visibility(self):
        c = good()
        c["queue"]["visibility_seconds"] = 0
        self.assertTrue(any("visibility_seconds" in f for f in auditor.audit_config(c)))


class TestConsumer(unittest.TestCase):
    def test_timeout_exceeds_visibility(self):
        c = good()
        c["consumer"]["function_timeout_seconds"] = 90
        self.assertTrue(any("visibility timeout" in f for f in auditor.audit_config(c)))

    def test_batch_too_large(self):
        c = good()
        c["consumer"]["batch_size"] = 500
        self.assertTrue(any("batch_size" in f for f in auditor.audit_config(c)))


class TestMessages(unittest.TestCase):
    def test_empty_messages(self):
        c = good()
        c["messages"] = []
        self.assertIn("messages must be a non-empty JSON array", auditor.audit_config(c))

    def test_oversize_payload(self):
        c = good()
        c["messages"][0]["bytes"] = 300000
        self.assertTrue(any("payload limit" in f for f in auditor.audit_config(c)))

    def test_missing_idempotency_key(self):
        c = good()
        del c["messages"][1]["idempotency_key"]
        self.assertTrue(any("idempotency" in f for f in auditor.audit_config(c)))

    def test_message_not_object(self):
        c = good()
        c["messages"][0] = "m-1"
        self.assertTrue(any("JSON object" in f for f in auditor.audit_config(c)))


if __name__ == "__main__":
    unittest.main()
