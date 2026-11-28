# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- [GitHub Codespaces](https://docs.github.com/en/codespaces) support through a
  dev container configuration in `.devcontainer/`. It installs mise, the pinned
  tools, and the pre-commit hooks. AWS credentials come from the
  `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` Codespaces secrets, which also
  back the `tf-admin-account` profile.
- `make devcontainer-up`, `devcontainer-rebuild`, `devcontainer-shell` and
  `devcontainer-down` to run the dev container locally with Docker. The shell
  receives the credentials of a local AWS profile (`tf-admin-account` by
  default, set with `DEVCONTAINER_AWS_PROFILE`) in place of the Codespaces
  secrets, including session tokens.
- Customer managed KMS key (`alias/terraform-state-audit`) for encrypting
  CloudTrail logs of state bucket access. Decryption is granted through IAM.
  Run `make init-admin` to apply.
- CloudTrail trail (`terraform-state-audit`) recording S3 data events
  (object reads, writes and deletes, including `.tflock` lock files) for the
  state bucket, delivered to a new `terraform-skeleton-state-audit-logs`
  bucket encrypted with the audit KMS key, with log file integrity validation.
  The bucket policy rejects any object write not encrypted with the audit key.
  New stack parameter `StateAuditLogBucketName`. Data events are billed per
  event. Run `make init-admin` to apply.
- `StateAuditLogEncryption` stack parameter (`KMS` by default, or `SSE-S3`) to
  make the audit KMS key optional. `SSE-S3` skips creating the key (saving its
  ~$1-3/month) and encrypts audit logs with S3 managed keys, so anyone with S3
  read access to the bucket can read them. Set it with
  `make init-admin STATE_AUDIT_LOG_ENCRYPTION=SSE-S3`. Switching from `KMS` to
  `SSE-S3` retains the key, which is still needed to read older logs.

### Changed

- **Breaking:** Replace terraform (0.13.5) with [OpenTofu](https://opentofu.org/)
  1.13.10, pinned in `mise.toml`. Terragrunt runs `tofu` by default, and
  `make test-modules` now runs `tofu test`. Unit lock files now reference
  `registry.opentofu.org` providers. OpenTofu reads existing terraform state;
  run `terragrunt run --all plan` before applying and expect no changes. See
  the [OpenTofu migration guide](https://opentofu.org/docs/intro/migration/).
  The dev container installs the OpenTofu VS Code extension in place of the
  HashiCorp Terraform one.
- Share one provider cache across units and module tests. Terragrunt enables
  OpenTofu's provider cache automatically, so units link to a single copy of
  each provider in the user cache directory instead of keeping their own
  (about 650 MB per copy of the AWS provider). `make test-modules` uses the
  same cache.
- Fetch pre-commit hook repositories over HTTPS instead of SSH, so hooks
  install without a GitHub SSH key (for example, in Codespaces or CI)
- Upgrade terragrunt from 0.26.4 to 1.2.3
- Replace tfenv and tgenv with [mise](https://mise.jdx.dev/) for managing OpenTofu
  and terragrunt versions. Versions are pinned in `mise.toml`, replacing
  `.terraform-version` and `.terragrunt-version`. Run `mise install` to install them.
- Pin pre-commit (4.7.0), python (3.14.10), jq (1.8.2), and the AWS CLI (2.42.4)
  in `mise.toml` so `mise install` provides every tool the repo needs. Python
  stays on 3.14 because cfn-lint does not yet support 3.15. Delete `.venv` to
  rebuild the test environment on the pinned python.
- Adopt official [terragrunt terminology](https://docs.terragrunt.com/getting-started/terminology/):
  - Rename `deployments/` to `live/`. Each directory under it containing a
    `terragrunt.hcl` file is a terragrunt [unit](https://docs.terragrunt.com/features/units/).
  - Move root modules from `modules/stacks/<tier>/<module>` to `modules/<tier>/<module>`,
    since a terragrunt [stack](https://docs.terragrunt.com/features/stacks/) is a collection of units
  - Rename `modules/components/` to `modules/lib/` for child modules meant to be reused
    by other modules rather than deployed directly
  - **Breaking:** rename the standard `tf.deployment` resource tag to `tf.unit`. Applying
    re-tags every managed resource; update anything that filters on `tf.deployment`.
  - Remote state keys are unchanged
- Document `terragrunt run --all` in place of the legacy `plan-all` style commands
- Grant `s3:DeleteObject` on `*.tflock` objects in the state bucket to the
  `TerraformStateReadWrite` policy and the state bucket policy, in preparation
  for S3 native state locking (`use_lockfile`). Run `make init-admin` to apply.
- Replace the deprecated `dynamodb_table` S3 backend parameter with
  `use_lockfile = true`, switching state locking from DynamoDB to S3 native
  lock files. Ensure no runs are in progress when switching, since old and new
  configurations do not see each other's locks.

### Removed

- The DynamoDB state lock table, its `LockTableName` stack parameter, and the
  backend role's DynamoDB permissions. The table has `DeletionPolicy: Retain`,
  so `make init-admin` removes it from the stack but leaves it in the account;
  delete `terraform-skeleton-state-locks` manually once no longer needed.
- S3 server access logging for the state bucket, superseded by the CloudTrail
  state audit trail. Access logs could not be delivered usably to the SSE-KMS
  encrypted log bucket: delivered objects were encrypted with a key outside the
  account and could not be decrypted. Removes the `TerraformStateLogBucket`
  resource, its `StateLogBucketName` stack parameter, and the remote state
  `accesslogging_bucket_name` setting. The bucket has `DeletionPolicy: Retain`,
  so `make init-admin` removes it from the stack but leaves it in the account;
  delete `terraform-skeleton-state-logs` manually once no longer needed.

## [v1.5.0] - 2021-02-25

Companion blog post:

https://thirstydeveloper.io/tf-skeleton/2021/02/25/part-6-protecting-state.html

### Added

* Bucket policy restricting access to state bucket
* Encrypted log bucket
* Explicitly block public access to log bucket

### Removed

* Backend role's ability to create state bucket, log bucket, and lock table since
  those are now managed by CloudFormation

## [v1.4.0] - 2021-02-17

Companion blog post:

https://thirstydeveloper.io/tf-skeleton/2021/02/17/part-5-cfn-terraform-state.html

### Added

* Terraform operational infrastructure to CloudFormation (state bucket, log bucket, and lock table)
* Makefile targets for importing terragrunt-created operational infrastructure to CloudFormation

## [v1.3.0] - 2021-02-10

Companion blog post:

https://thirstydeveloper.io/tf-skeleton/2021/02/10/part-4-backend-role.html

### Added

* TerraformBackend IAM role, created by CloudFormation stack. Access restricted by IAM
  principal tag.
* Use of TerraformBackend IAM role by S3 remote state backend
* CloudFormation pre-commit hook (cfn-python-lint v0.44.5)
* Makefile for deploying CloudFormation stack and initializing all deployments

### Changed

* Excluded .cf.yml / .cf.yaml files from YAML pre-commit hook since it can't handle
  CloudFormation template interpolation

## [v1.2.0] - 2021-01-28

Companion blog post:

https://thirstydeveloper.io/tf-skeleton/2021/01/28/part-3-aws-backend.html

### Changed

* Changed state storage backend from local to S3

## [v1.1.0] - 2020-12-06

Companion blog post:

https://thirstydeveloper.io/tf-skeleton/2021/01/23/part-2-variables.html

### Added

* Loading variable values from config.yml files

## [v1.0.0] - 2020-11-24

Companion blog post:

https://thirstydeveloper.io/2021/01/17/part-1-organizing-terragrunt.html

### Added

* .gitignore from [gitignore.io](https://www.toptal.com/developers/gitignore/api/terraform,terragrunt)
* Set [tfenv](https://github.com/tfutils/tfenv) .terraform-version to 0.13.5
* Set [tgenv](https://github.com/cunymatthieu/tgenv) .terragrunt-version to 0.26.4
* Add initial [pre-commit](https://pre-commit.com/) hooks
* Initial skeleton deployments
