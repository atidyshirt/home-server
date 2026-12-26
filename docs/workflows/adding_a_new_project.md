# Adding a new project

Onboarding a project (its own repo, own build/deploy pipeline, own namespace) — `golfapp` is
the worked example throughout. Four steps: an `AppProject` (Pulumi), project defaults (git), an
appset (git), the deploy settings (GitHub).

Not the same as [pr-workflow.md](../pr-workflow.md)'s "Adding a new app" — that's for platform
addons living in this repo. A project has its own source + deploy repos (from the templates
below) and its own CI pipeline.

## 0. Scaffold from the templates

- [homelab-app-template](https://github.com/atidyshirt/homelab-app-template) → your new source
  repo. Dockerfile + the workflow that builds the image and commits its tag.
- [homelab-deploy-template](https://github.com/atidyshirt/homelab-deploy-template) → your new
  deploy repo. `Rollout`/`Service`/`HTTPRoute` with canary + a preview hostname.

Replace the `REPLACE_ME`/`REPLACE_ORG` placeholders in both. Keep them as two separate repos —
the pipeline's own image-tag-bump commits shouldn't collide with your app commits.

## 1. AppProject (Pulumi)

Add an `AppProject` to `bootstrap/argocd/projects.yaml`, scoped to your project's namespace:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: <name>-application
  namespace: argocd
spec:
  description: <name>-application
  sourceRepos:
    - https://github.com/atidyshirt/<name>-platform
  destinations:
    - server: https://kubernetes.default.svc
      namespace: <name>
  clusterResourceWhitelist:
    - group: ''
      kind: Namespace
```

`clusterResourceWhitelist` is needed because `CreateNamespace=true` (step 3) creates a
cluster-scoped `Namespace` — AppProjects default-deny those.

This is the one step that needs Pulumi: `bootstrap/argocd/*.yaml` is applied directly, not
gitops-synced, because an `Application` referencing an `AppProject` that doesn't exist yet fails
to sync — it can't wait on ArgoCD's own git loop.

```bash
cd provisioning/pulumi
PULUMI_CONFIG_PASSPHRASE=<passphrase> pulumi up
```

## 2. Project defaults (git)

Add your project as one more `list` element to `addons/addon-project-template-appset.yaml`:

```yaml
                - name: <name>
                  namespace: <name>
```

This is what actually makes your namespace usable — a restrictive default `ServiceAccount`
(read-only on a small resource allowlist, `automountServiceAccountToken: false`) and the shared
GHCR pull secret (your images are private by default; nothing else makes them pullable). It
lives here rather than in your own appset because it needs cluster-elevated permission
(RBAC/`ServiceAccount` edits) your project's own `AppProject` shouldn't have — see
`applications/project-template/base`.

Push.

## 3. Appset (git)

Add `addons/addon-<name>-appset.yaml`:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: <name>
  namespace: argocd
spec:
  generators:
    - clusters: {}
  template:
    metadata:
      name: <name>
    spec:
      project: <name>-application
      source:
        repoURL: https://github.com/atidyshirt/<name>-platform
        targetRevision: main
        path: deploy
        kustomize:
          commonAnnotations:
            addons_domain: '{{metadata.annotations.addons_domain}}'
      destination:
        server: https://kubernetes.default.svc
        namespace: <name>
      syncPolicy:
        automated:
          selfHeal: true
          prune: true
        syncOptions:
          - CreateNamespace=true
          - ServerSideApply=true
```

Push. From here it's pure GitOps — `root-app.yaml` already scans `addons/*-appset.yaml`.

> [!NOTE]
> Multiple environments in one deploy repo (a monorepo, e.g. `golfapp-platform`)? Use a
> kustomize base/overlays layout — `deploy/base/` plus one `deploy/overlays/<env>/` per
> environment — and point each `ApplicationSet`'s `path` at the relevant overlay. One
> `Application` per environment, still one commit per app from the build pipeline.

## 4. Deploy settings (GitHub)

1. Give the `gitops-bot` token write access to `atidyshirt/<name>-platform`.
2. In your source repo, open Settings → Secrets and variables → Actions, and add:

| Type | Name | Value |
| --- | --- | --- |
| Variable | `DEPLOY_REPO` | `atidyshirt/<name>-platform` |
| Secret | `GITOPS_TOKEN` | the `gitops-bot` token from 1Password |
| Secret | `GHCR_PUSH_TOKEN` | the `ghcr-push` token from 1Password |

## Done when

A push to `main` in your source repo builds the image, pushes it to GHCR, and commits the tag to
your deploy repo → ArgoCD syncs → the Rollout canaries in, paused, at
`<app>-canary.homelab.arpa`.
