---
name: terraform-review
description: Review Terraform modules/plans for correctness, drift risk, and security. Use when the user shares a `.tf` file, `terraform plan` output, or asks for a pre-apply review of IaC changes — especially AWS/IAM/VPC resources.
---

# Terraform Review

Use this skill before a `terraform apply` or to audit a module.

## Startup Rules

1. Propose-only. Never run `terraform apply`, `terraform destroy`, `terraform state rm`, `terraform import`.
2. `terraform plan`, `terraform validate`, `terraform fmt -check`, `tflint`, `tfsec`/`checkov` are allowed.

## Review Checklist

### State & providers
- [ ] Remote state backend configured (S3 + DynamoDB lock or equivalent)
- [ ] Provider version constraints pinned (`~> X.Y`)
- [ ] `required_version` set on the root module
- [ ] Workspace or env separation (no prod+dev sharing state)

### Resources (AWS focus)
- [ ] No resource has wildcard IAM (`"*"` action on `"*"` resource) without justification
- [ ] S3 buckets: block public access, versioning on, server-side encryption, lifecycle policy
- [ ] RDS/Aurora: storage encrypted, backup retention >= 7d, `deletion_protection: true` for prod
- [ ] Security groups: no `0.0.0.0/0` on sensitive ports (22, 3306, 5432, 6379, 27017)
- [ ] Secrets via `aws_secretsmanager_secret`, not raw strings in tf or tfvars

### Module quality
- [ ] `variable` blocks have `type`, `description`, and `default` (or are required)
- [ ] `output` blocks have `description`
- [ ] `sensitive = true` on any output exposing creds/URLs/tokens
- [ ] No hardcoded account IDs or region strings (use data sources)

### Plan review
- [ ] No `-/+` destroy-and-replace on stateful resources (RDS, EBS, EFS)
- [ ] No unintended `destroy` on anything in prod
- [ ] Count/for_each changes that would ripple → review impact

## Workflow

1. `terraform fmt -check -recursive` — flag unformatted
2. `terraform validate`
3. `terraform plan -out tfplan && terraform show -json tfplan | jq '.resource_changes[] | {address, actions}'`
4. `tfsec .` or `checkov -d .` if present
5. Walk the checklist; for failures, cite file:line + minimal fix.

## Output Format

```
Plan summary: N create, M update, X destroy, Y replace
High-risk changes: <list destroys/replaces on stateful resources>
Security findings: <tfsec/checkov top 5>
Proposed fixes: <ranked by blast radius>
Approval gate: <safe-to-apply / needs-changes / block>
```

## Safety

- Treat any plan with `destroy` on RDS/EBS/EFS/Route53 hosted zones as **requires-explicit-approval**.
- If the plan targets an unfamiliar AWS account, stop and confirm `aws sts get-caller-identity` expected value.
