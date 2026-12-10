# oci-queue-event-workflow

Reference Terraform for running a work queue on **OCI Queue** with a **Functions** consumer, a dead-letter queue, scoped IAM, and alarms on backlog depth. Plus a dependency-free Python auditor that checks a queue consumer document against the delivery guardrails this repo enforces in Terraform.

Everything here is code and local tests. Nothing is deployed.

## Deployment status

**Not deployed. Nothing in this repository has been applied to a real OCI tenancy.**

- No OCI resource exists in any tenancy as a result of this repo.
- The Terraform has been formatted, initialized with `-backend=false`, validated, and exercised with `terraform test` against a **mocked provider** (`mock_provider "oci"`). Mocked values are not proof of what the real service accepts.
- The Python tests run entirely offline on hand-written JSON. `audit/sample_queue_config.json` is a **simulated** sample document, not an export from OCI.
- The CI workflow runs the same offline checks. A green CI run means the code parses, formats and passes its own tests. It does not mean any queue, function or alarm exists.
- Deploying this would create billable resources (queue, functions application, notifications topic). It needs an approved tenancy, a real function image in OCIR, a private subnet, and an email endpoint. None of that is included.

## What it builds

```
terraform/
  modules/queue/        oci_queue_queue: work queue + separate dead-letter queue
  modules/consumer/     functions application + function + dynamic group + scoped policy
  modules/monitoring/   ONS topic + email subscription + two alarms on oci_queue metrics
  environments/dev/     wires the three modules, tfvars example, terraform test
audit/
  message_batch_auditor.py     guardrail checker (stdlib only)
  sample_queue_config.json     simulated sample input
tests/
  test_message_batch_auditor.py
  test_hcl_hygiene.py
```

### Queue settings and why

| Setting | Value | Reason |
| --- | --- | --- |
| `visibility_in_seconds` | 30 | Long enough for a normal batch, short enough that a crashed consumer's messages come back quickly |
| `timeout_in_seconds` | 30 | Queue-side processing timeout, kept in step with visibility |
| `retention_in_seconds` | 3600 | An hour of replay window after consumption |
| `dead_letter_queue_delivery_count` | 5 | A poison message stops after five attempts instead of looping forever |
| dead-letter queue | separate queue | Keeps failed messages inspectable without blocking the work queue |

The consumer function runs with `timeout_in_seconds = 25`, deliberately shorter than the 30 second visibility timeout. If the function timeout were the longer of the two, a slow invocation would be redelivered while it is still running, which is the classic duplicate-processing bug on queue consumers.

The function image is wired through `source_details` (`source_type = "CONTAINER_IMAGE"`) because the top-level `image` argument is deprecated in provider 9.x.

### IAM

A dynamic group matches functions in the compartment, and the policy grants only `use queues` and `use fn-invocation` in that compartment. Every statement is compartment-scoped; `tests/test_hcl_hygiene.py` fails if a statement is not.

### Alarms

Two alarms on the `oci_queue` namespace, both notifying one ONS topic:

- `queue-backlog-high`: queue depth above 1000 for 5 minutes, `CRITICAL`.
- `dlq-messages-present`: any message in the dead-letter queue, `WARNING`. Any DLQ traffic deserves a look even when it is one message.

## The auditor

`audit/message_batch_auditor.py` takes a JSON document on stdin and prints a verdict:

```bash
python3 audit/message_batch_auditor.py < audit/sample_queue_config.json
```

It flags: missing dead-letter queue, `dlq_delivery_count` outside 1-20, retention under 60 seconds, a non-positive visibility timeout, a function timeout longer than the visibility timeout, batch size outside 1-50, payloads over 256 KB, and messages without an idempotency key. Exit output is `{"ok": ..., "verdict": "pass"|"fail", "findings": [...]}`.

Input shape:

```json
{"queue": {"visibility_seconds": 30, "retention_seconds": 3600,
           "dlq": true, "dlq_delivery_count": 5},
 "consumer": {"function_timeout_seconds": 25, "batch_size": 10},
 "messages": [{"id": "m-1", "bytes": 512, "idempotency_key": "order-1"}]}
```

## Tests

Run locally:

```bash
python3 -m unittest discover -s tests -v          # 22 tests
terraform fmt -check -recursive terraform
terraform -chdir=terraform/environments/dev init -backend=false
terraform -chdir=terraform/environments/dev validate
terraform -chdir=terraform/environments/dev test    # 1 run, 11 assertions
```

- `test_message_batch_auditor.py` (16 tests): valid document passes, each guardrail trips on a broken document, invalid JSON and non-object input are rejected.
- `test_hcl_hygiene.py` (6 tests): no real-looking OCIDs or key material committed, no `terraform.tfvars` committed, every module has the expected files, the environment wires all three modules, queue has a DLQ and retention, the consumer is on a private subnet, alarms read `oci_queue`, the CI workflow exists.
- `tests/architecture.tftest.hcl`: applies against a mocked provider and asserts visibility 30, retention >= 60, DLQ delivery count 5, a separate DLQ, function timeout below the visibility timeout, one subnet on the functions application, compartment-scoped policy statements, `oci_queue` namespace, `CRITICAL` backlog severity, both alarms enabled, and alarms pointed at the ONS topic.

## Deploying for real (not done here)

1. Pick a tenancy and region you are allowed to spend in. Queue, Functions and Notifications are billable beyond the free tier.
2. Build and push the consumer image to OCIR, then set `function_image`.
3. Provide a private subnet with a service gateway for Functions, plus `tenancy_ocid`, `compartment_ocid` and `alarm_email` in `terraform.tfvars`.
4. `terraform apply`, then send a message and confirm it is consumed and that a deliberately failing message lands in the DLQ after five attempts.
5. Confirm both alarms fire by pushing a real backlog and by forcing a poison message.

Steps 4 and 5 are the only way to know this works. The mocked tests above do not.

## License

MIT.
