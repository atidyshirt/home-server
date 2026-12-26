# Deploy from GitHub-hosted jobs, not an in-cluster pipeline

## Status

Accepted. Supersedes
[Use Argo Workflows for image builds](use-argo-workflows-for-image-builds.md),
[Use ARC only as a trigger bridge](use-arc-as-trigger-bridge-only.md),
[Scope ARC runners per-repo](scope-arc-runners-per-repo.md),
[Run EventBus JetStream single-replica](run-single-replica-eventbus-jetstream.md), and
[Build golfapp's images with GitHub Actions](build-golfapp-images-with-github-actions.md).

## Context

GitHub-hosted runners already build the golfapp images. The runners, Argo Events, and Argo
Workflows then did one task: commit an image tag to `golfapp-platform`. That repo is on GitHub, so
the task does not need the home network. The three systems used 10 always-on pods and
approximately 230 Mi of memory on the Pi. On 30 and 31 August 2026, 11 deploys waited 23 hours for
a runner and were then cancelled.

## Decision

The GitHub-hosted build job commits the image tag. ARC, Argo Events, and Argo Workflows go.

## Alternatives Considered

- **Keep ARC only**: rejected. A runner fault still blocks deploys.
- **Keep Argo only**: rejected. GitHub cannot reach the cluster, so it needs a new poller.

## Consequences

- Deploys use the GitHub Actions minutes of a private repo and stop when GitHub Actions stops.
- The `gitops-bot` token is a secret in each source repo. A person who can change the workflows
  there can write to the deploy repos.
- The cluster cannot build images.
