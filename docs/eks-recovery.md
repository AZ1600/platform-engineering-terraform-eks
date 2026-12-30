# EKS recovery exercise

This tabletop exercise uses the dev configuration. No AWS credentials are needed for the rehearsal. Record live evidence separately when a test environment is available.

## What can fail together?

The dev environment passes the network module's private subnet IDs into the EKS module. The network module checks the requested zones and subnet counts. The EKS module checks the ID list. Neither check confirms the deployed placement of workers or replicas. Dev shares a single NAT gateway, which creates a shared outbound dependency. `environments/prod` creates one per zone to remove it.

## Rehearse locally

From the repository root, run:

```sh
terraform -chdir=modules/network init -backend=false
terraform -chdir=modules/network test
terraform -chdir=modules/eks init -backend=false
terraform -chdir=modules/eks test
```

Both suites use mocks. Look for rejected single and duplicate zones in the network suite, then rejected single and duplicate subnet IDs and an accepted three-subnet list in EKS. Stop if any case fails. No infrastructure changes are required.

## Scenario 1 — Loss of one zone

Assume the zone hosting the NAT gateway becomes unavailable. Have a responder explain how they would distinguish a failed workload from lost outbound access.

1. Identify affected services and pause releases. Compare ready replicas and node capacity across surviving zones. Check whether replacement pods are pending or failing image pulls.
2. From a host with approved private cluster access, inspect node zone labels, pod placement and events. Check subnet routes and egress separately. A running pod can still lose external dependencies.
3. Verify spare capacity, storage placement and working egress before shifting traffic. Escalate if there is no tested recovery path. Avoid draining healthy nodes or improvising route changes.
4. Require a successful user request, a fresh image pull, expected replica readiness and stable error rates before declaring recovery.

## Scenario 2 — State loss or accidental deletion

Pause writers. Identify the last known good commit, backend key and state version. Verify that a protected, readable state copy exists and that the recovery operator has access. If it is missing, escalate before making changes.

Rehearse restoration into a separate backend key in an isolated environment. Compare the recovered resource inventory with live inventory and review a plan for unintended deletions or replacements. Require peer approval before any production recovery. Never commit state or credentials.

Terraform state tracks resources. Restore application records and persistent volumes from their own backups. Before a live drill, record the backup owner, retention, latest successful backup and evidence of a restore. Treat any missing evidence as an open risk.

## Measure a drill

Example targets for discussion only: restore service within 60 minutes (RTO) and lose at most 15 minutes of committed data (RPO). These targets have not been demonstrated.

Record the incident start, first verified healthy request, newest recovered record, failed checks and follow-up owner. Measure downtime from impact to verified recovery and data loss from the latest recovered record to the incident. If a timestamp is missing, mark the measure unknown.
