"""Queue message batch auditor (dependency-free).

Checks a queue consumer configuration document (JSON) against delivery
guardrails: a dead-letter queue with a bounded delivery count, visibility
timeout shorter than the function timeout, retention long enough for replay,
idempotency keys on every message, and payloads within the 256 KB limit. Runs
offline; input shape:

  {"queue": {"visibility_seconds": 30, "retention_seconds": 3600,
             "dlq": true, "dlq_delivery_count": 5},
   "consumer": {"function_timeout_seconds": 60, "batch_size": 10},
   "messages": [{"id": "m-1", "bytes": 512, "idempotency_key": "order-1"}]}

NOTE: this tool does not call OCI. The bundled sample is simulated,
hand-written data, clearly labeled.
"""

import json
import sys

MAX_PAYLOAD_BYTES = 256 * 1024
MAX_BATCH_SIZE = 50
MIN_RETENTION = 60


def validate_queue(queue):
    """Return problems with the queue block."""
    if not isinstance(queue, dict):
        return ["queue must be a JSON object"]
    problems = []
    vis = queue.get("visibility_seconds")
    if isinstance(vis, bool) or not isinstance(vis, (int, float)) or vis < 1:
        problems.append("visibility_seconds must be a positive number")
    ret = queue.get("retention_seconds")
    if isinstance(ret, bool) or not isinstance(ret, (int, float)) or ret < MIN_RETENTION:
        problems.append("retention_seconds must be at least %d for replay" % MIN_RETENTION)
    if queue.get("dlq") is not True:
        problems.append("a dead-letter queue must be configured")
    count = queue.get("dlq_delivery_count")
    if isinstance(count, bool) or not isinstance(count, int) or count < 1 or count > 20:
        problems.append("dlq_delivery_count must be 1-20")
    return problems


def validate_consumer(consumer, queue):
    """Return problems with the consumer block."""
    if not isinstance(consumer, dict):
        return ["consumer must be a JSON object"]
    problems = []
    timeout = consumer.get("function_timeout_seconds")
    if isinstance(timeout, bool) or not isinstance(timeout, (int, float)) or timeout < 1:
        problems.append("function_timeout_seconds must be a positive number")
        return problems
    vis = queue.get("visibility_seconds") if isinstance(queue, dict) else None
    if isinstance(vis, (int, float)) and not isinstance(vis, bool) and timeout > vis:
        problems.append("function timeout must not exceed the visibility timeout")
    batch = consumer.get("batch_size")
    if isinstance(batch, bool) or not isinstance(batch, int) or batch < 1 or batch > MAX_BATCH_SIZE:
        problems.append("batch_size must be 1-%d" % MAX_BATCH_SIZE)
    return problems


def validate_messages(messages):
    """Return problems with the message list."""
    if not isinstance(messages, list) or not messages:
        return ["messages must be a non-empty JSON array"]
    problems = []
    for msg in messages:
        if not isinstance(msg, dict):
            problems.append("every message must be a JSON object")
            continue
        name = msg.get("id")
        size = msg.get("bytes")
        if isinstance(size, bool) or not isinstance(size, int) or size < 1:
            problems.append("message %r must declare a positive byte size" % name)
        elif size > MAX_PAYLOAD_BYTES:
            problems.append("message %r exceeds the %d byte payload limit"
                            % (name, MAX_PAYLOAD_BYTES))
        if not msg.get("idempotency_key"):
            problems.append("message %r has no idempotency key" % name)
    return problems


def audit_config(cfg):
    """Audit a parsed consumer document and return a list of findings."""
    queue = cfg.get("queue", {})
    findings = []
    findings.extend(validate_queue(queue))
    findings.extend(validate_consumer(cfg.get("consumer", {}), queue))
    findings.extend(validate_messages(cfg.get("messages", [])))
    return findings


def handle(raw):
    """Entry point: raw JSON document -> result dict."""
    try:
        cfg = json.loads(raw)
    except (TypeError, ValueError):
        return {"ok": False, "error": "invalid JSON"}
    if not isinstance(cfg, dict):
        return {"ok": False, "error": "document must be a JSON object"}
    findings = audit_config(cfg)
    return {
        "ok": True,
        "verdict": "pass" if not findings else "fail",
        "findings": findings,
    }


if __name__ == "__main__":
    data = sys.stdin.read()
    print(json.dumps(handle(data), indent=2, sort_keys=True))
