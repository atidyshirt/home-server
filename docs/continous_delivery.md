# Continuous delivery

Every project uses the same path: a GitHub-hosted job builds the image and commits its tag to the
deploy repo. ArgoCD and Argo Rollouts do the rest.

```mermaid
flowchart LR
    Push["git push<br/>(source repo)"] --> Build["GitHub-hosted job<br/>build + push to GHCR"]
    Build -->|"kustomize edit set image<br/>+ git commit/push"| DeployRepo["deploy repo"]
    DeployRepo -->|sync| ArgoCD["ArgoCD"]
    ArgoCD --> Rollout["Argo Rollouts"]
```

No part of the pipeline connects from GitHub to the home network. ArgoCD reads the deploy repo
from inside the cluster (see [the ADR](adr/deploy-from-github-hosted-jobs.md)).

## Build and tag commit

The workflow in the source repo has one job:

1. Build the arm64 image on `ubuntu-24.04-arm` and push it to `ghcr.io/<org>/<image>:<sha>`
   (see [the ADR](adr/use-ghcr-for-container-registry.md)).
2. Run `kustomize edit set image` in the deploy repo, then commit and push with the `gitops-bot`
   token (see [the ADR](adr/commit-image-tags-back-to-git.md)).

## ArgoCD and Argo Rollouts

ArgoCD syncs the new commit. The `Rollout` in the deploy repo sets the release strategy. The
default is a canary that pauses until a person runs `kubectl argo rollouts promote` (see
[the ADR](adr/use-canary-with-manual-pause-for-rollouts.md)). The paused canary has its own
hostname, `<app>-canary.homelab.arpa`.

## Onboarding

[docs/workflows/adding_a_new_project.md](workflows/adding_a_new_project.md).
