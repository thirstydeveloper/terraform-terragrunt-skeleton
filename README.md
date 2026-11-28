# terraform-terragrunt-skeleton [![pre-commit](https://img.shields.io/badge/pre--commit-enabled-brightgreen?logo=pre-commit&logoColor=white)](https://github.com/pre-commit/pre-commit)

This repository implements a skeleton repository for teams to use when first
getting started with [OpenTofu](https://opentofu.org/), the open source fork of
terraform. It uses
[terragrunt](https://terragrunt.gruntwork.io/) as a workflow tool.

For a step-by-step guide for how this repo was built, the why behind it, and
how to use it, see this blog series:

https://thirstydeveloper.io/series/tf-skeleton

## Prerequisites

You will need:

1. An AWS account for storing remote state in S3
1. An IAM user in that account with
    1. Administrative access
    1. An [IAM user tag](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_tags_users.html)
       of `Terraformer` set to `Admin`
1. Credentials for the above IAM user configured in the terminal used for running
   `tofu` and `terragrunt` commands

If you prefer to work from a very basic version of this skeleton that instead
uses the local filesystem backend, use branch
[release/1.1](https://github.com/thirstydeveloper/terraform-terragrunt-skeleton/tree/release/1.1).

This project uses [mise](https://mise.jdx.dev/) to manage the versions of
the tools it needs, pinned in `mise.toml`:

* OpenTofu and terragrunt
* [pre-commit](https://pre-commit.com/) for running syntax, semantic, and style checks on `git commit`
* python, for the pytest suite in `tests/`
* the AWS CLI and jq, used by the `Makefile`

After installing mise, run `mise install` from the clone of this repository
to install the pinned tools. Then, run `pre-commit install` to install the
pre-commit hooks.

### GitHub Codespaces

The repository includes a [dev container](https://containers.dev/) configuration
in `.devcontainer/`, so it can be used from
[GitHub Codespaces](https://docs.github.com/en/codespaces). When a codespace
is created, it installs mise, the pinned tools, and the pre-commit hooks.

To give the codespace AWS credentials, create two
[Codespaces secrets](https://docs.github.com/en/codespaces/managing-your-codespaces/managing-your-account-specific-secrets-for-github-codespaces)
at https://github.com/settings/codespaces and give this repository access to them:

* `AWS_ACCESS_KEY_ID`
* `AWS_SECRET_ACCESS_KEY`

Codespaces exposes them as environment variables, which OpenTofu, terragrunt
and the AWS CLI use directly. The codespace also defines the `tf-admin-account`
profile, which reads the same secrets through a
[`credential_process`](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sourcing-external.html),
so you don't need to create that profile yourself. Secrets are read when a
codespace starts, so restart running codespaces after changing them.

To run the same dev container locally with Docker:

* `make devcontainer-up` builds and starts it (`make devcontainer-rebuild`
  recreates it after changes to `.devcontainer/`)
* `make devcontainer-shell` opens a shell in it. It passes the credentials of
  your local `tf-admin-account` profile in place of the Codespaces secrets;
  override the profile with `DEVCONTAINER_AWS_PROFILE=<profile>`.
* `make devcontainer-down` removes it

## Initialization

1. Create an [AWS credentials profile](https://docs.aws.amazon.com/sdk-for-php/v3/developer-guide/guide_credentials_profiles.html)
named `tf-admin-account`
2. Run `make init-admin` to deploy a CloudFormation stack to that account containing
[the infrastructure terraform needs to run](https://thirstydeveloper.io/tf-skeleton/2021/02/17/part-5-cfn-terraform-state.html)

## Usage

Each directory under `live/` that contains a `terragrunt.hcl` file is a
terragrunt [unit](https://docs.terragrunt.com/features/units/). Run
`terragrunt` commands from a unit directory to operate on that unit.

Any directory above a set of units is an
[implicit stack](https://docs.terragrunt.com/features/stacks/). Use
[`terragrunt run --all`](https://docs.terragrunt.com/reference/cli/commands/run/)
from the repository root, `live/`, or any directory underneath it to
operate on every unit in that stack. For instance:

* Run `terragrunt run --all plan` from the repository root to generate plans
  for all units.
* Run `terragrunt run --all plan` from `live/app/dev` to generate plans
  for all `app/dev` units.

### Provider cache

Terragrunt points OpenTofu at a shared provider cache in your user cache
directory (`~/Library/Caches/terragrunt/providers` on macOS,
`~/.cache/terragrunt/providers` on Linux), so each provider version is
downloaded once and units link to it rather than keeping their own copy.
`make test-modules` reuses the same cache. To reclaim space from old provider
versions, delete that directory; it is repopulated on the next `init`.

## Testing

Run `make test` to run all tests, or run each layer on its own:

* `make test-modules` runs [`tofu test`](https://opentofu.org/docs/cli/commands/test/)
  for every module under `modules/`. Test files live in each
  module's `tests/` directory. The AWS provider is mocked, so no credentials
  are needed.
* `make test-config` runs the pytest suite in `tests/`. It runs
  `terragrunt render --json` for every unit and checks the resolved
  inputs (YAML config merging), tags, remote state key, and module source.
  `root.hcl` calls `get_aws_account_id()`, so these tests need AWS
  credentials and are skipped without them.

For additional guidance, see the companion blog series:

https://thirstydeveloper.io/series/tf-skeleton
