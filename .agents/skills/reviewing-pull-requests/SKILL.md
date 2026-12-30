---
name: reviewing-pull-requests
description: Use when reviewing a pull request or Renovate update in this Flux repository, or when examining what a change under kubernetes/ affects. Covers finding a dependency upstream, breaking changes, Renovate rules here, searching what depends on a change, and what evidence proves.
---

# Reviewing pull requests in home-ops

Flux reconciles `kubernetes/` from `main`, so a merge rolls out within minutes. This repository manages secrets with ExternalSecret resources backed by the `bitwarden` ClusterSecretStore. Judge secret key names and mappings from the manifests.

Use the sections below that fit the pull request:

- Use the Renovate updates section for a Renovate pull request on a `renovate/` branch.
- Use the changes under `kubernetes/` section for any change under `kubernetes/`, including a Renovate update.
- Use the `flate` skill to render and diff Flux manifests whenever a chart version or `HelmRelease` values change.
- Use the `acceptance-checks` skill to apply cluster standards and avoid false positives on accepted patterns.
- Use the evidence section for every review, and use the kritika section when the review runs in kritika.

## Renovate updates

Decide whether the update is safe to merge. Find what changed upstream between the old and new versions, and find whether anything in this repository depends on those changes. Read GitHub with `gh`. Read a changelog or documentation site with `curl`. Read an image or an OCI chart from its registry.

Read the pull request title, body, labels, and diff to collect these facts:

- The package name and its datasource (container image, Helm chart as an `OCIRepository`, GitHub Action, mise tool, Grafana dashboard, or Renovate preset).
- The old and new version or digest.
- The update type from the `type/*` label.
- The changed files that consume the dependency.

Read the collapsed Release Notes section in the Renovate body first because it contains upstream excerpts. If the excerpts are missing, cut off, or unclear, read the upstream release notes directly. If the update is a major release or skips multiple versions, read every intermediate release because breaking changes often land in the middle.

Read `.renovaterc.json5` and `.renovate/{autoMerge,changelogs,groups}.json5` to see how Renovate handles the pull request. `.renovate/autoMerge.json5` shows whether Renovate merges the pull request automatically, which makes this review the last look before merge. `.renovate/groups.json5` shows which pull requests update multiple packages at once. Review every package in a grouped pull request.

### Finding the upstream source

Use these rules to locate the upstream repository and release history:

- For a container image at `<registry>/<owner>/<repo>`, look at `<owner>/<repo>` on GitHub first. If that repository does not match, read the Renovate body or the `org.opencontainers.image.source` label on the image. This repository uses `mirror.gcr.io` in place of `docker.io`.
- For an image update, read the configuration of the pinned digest from the registry. Compare its version and revision labels with the release under review. On `ghcr.io/home-operations/*` images, the revision is a commit in `home-operations/containers`, not the app repository. Read that commit diff to see why a digest-only update rebuilt the image.
- If a new tag or digest drops a platform that the old one supported, compare the remaining platforms against the cluster nodes in `talos/topf.yaml`. All cluster nodes run `linux/amd64`, so an image without `linux/amd64` is a finding.
- For a Helm chart, read the `OCIRepository` block in `helmrelease.yaml` (`spec.chart.kind: OCIRepository`). `spec.chart.spec.url` gives the registry path and `spec.chart.spec.ref.tag` gives the version. A path under an owner (`oci://<registry>/<owner>/...`) usually maps to that owner on GitHub, and `sources` or `home` in `Chart.yaml` gives the repository. The configuration blob of the chart tag in the registry is its `Chart.yaml`.
- For a chart under `ghcr.io/home-operations/charts-mirror/<chart>`, read `apps/<chart>/metadata.yaml` in `home-operations/charts-mirror` to find the upstream Helm repository. Read the chart changelog and releases in that project's GitHub repository. Because chart version and `appVersion` move separately, read the chart changelog and also read the application changelog when `appVersion` changes.
- If a repository publishes multiple charts, its release tags often start with the chart name (`<chart>-1.2.3` instead of `v1.2.3`). If you do not find a release by version alone, list the releases and search for the chart name.
- For a digest-only update where the version tag did not change, compare the `created` and `revision` fields of the old and new digests. State whether the update is a security rebuild or a moving tag, and state what changed.
- If a release note references an issue or pull request such as `#2785`, read it with `gh issue view` or `gh pr view`. If the reference is an issue, find the merged pull request that closed it with `gh pr list -R <repo> --search "#<n>" --state merged`. The pull request shows the exact change and scope when the issue or release note does not.

### Finding breaking changes

Look for these breaking changes in every release, including minor and patch releases:

- Markers such as `BREAKING CHANGE`, `⚠`, or `!:`.
- Removed or renamed Helm values, CRD fields, environment variables, and flags.
- New minimum versions for Kubernetes, Flux, Talos, or the Linux kernel.
- One-way schema or data migrations.
- Changed defaults for authentication, storage class, ports, or probes.
- Deprecations that became errors, or new required keys with no default.
- Label values that changed while the label key stayed the same, or resource names that gained or lost a prefix. These changes break selectors that match the old value even when a search for the key still matches.

If a release note is vague, such as "Chart name prefix removed", read the upstream pull request or template to see whether it affects label values, resource names, or both.

An update can also change container images that do not appear in the diff. A chart or operator can change its default images, or stop setting them and fall back to another operator's built-in defaults. Read the chart or operator source at both the old and new versions, and name each changed default image with its old and new version. Because nothing in this repository pins those images, Renovate never opens a pull request for them and this review is the only place they appear. Unless `helmrelease.yaml` pins an image explicitly, the default comes from `values.yaml` at the new chart tag.

For an update under `kubernetes/`, render the manifests and search for dependents as the next section describes. If a breaking change touches nothing in this repository, do not raise a finding. Write one sentence in the summary and name the search that came up empty.

## Changes under `kubernetes/`

If a chart version or `HelmRelease` values change and `flate` is available, render the `HelmRelease` using the `flate` skill. Then search `kubernetes/` to find whether anything in this repository depends on what changed. The goal is not to see whether this repository sets the old field, but whether anything in this repository relies on it.

Search `kubernetes/` for these dependents:

- Label keys and values: search `matchLabels` and `selector` fields in monitors, network policies (including shared `*.netpol.tholinka.dev/*` pod labels), disruption budgets, PromQL alert rules, and Grafana dashboards.
- Resource names: search route backends, cross-namespace DNS names (`<name>.<namespace>.svc.cluster.local`), selectors, Flux `dependsOn` entries, and Flux `healthChecks`.
- Values, flags, and CRD fields: search `HelmRelease` `values`, `valuesFrom`, `postRenderers`, kustomize patches, shared components under `kubernetes/components/`, patches that the FluxInstance in `kubernetes/apps/flux-system/flux-operator/instance` applies to every `HelmRelease`, and custom resources that other apps create from the dependency's CRDs (`apiVersion: <group>`).

If an app stores its configuration on a volume through its own UI instead of in git, a search of this repository proves nothing about it. Report that affected UI integrations or options could not be examined here.

Before you suggest a renamed key or a new value, read the upstream pull request diff or the chart template at the new tag with `gh api -H "Accept: application/vnd.github.raw+json" repos/<owner>/<repo>/contents/<path>?ref=<tag>`. If you cannot read the upstream source, write a post-merge step instead of a code edit. A wrong edit is worse than no edit.

Anchor each finding to the changed line in the diff. Name the dependent file and line number in the explanation.

## What evidence proves

Write out each inference, and state only what the evidence supports. A successful chart render proves that the tag exists and that the values match the chart schema. If a release changes a default to a value that this repository already sets explicitly, the change has no effect here. However, if that release also adds a prerequisite such as a kernel or Kubernetes version, evaluate the prerequisite on its own.

Compare version requirements against the versions pinned in this repository, such as `talos/topf.yaml` for Talos and Kubernetes. Because a version pinned in git does not prove that a rollout reached every node, state that the result rests on the target in git.

Put the evidence inside the claim. Name the value found and the file or source it came from. "`auth.enabled: true` is already set in `helmrelease.yaml`" carries proof, while "auth reviewed" does not. If the repository cannot prove a claim, state what you could not examine and what to look at after the merge.

## Running in kritika

The confidence scorer in kritika judges a review by its listed evidence lines and sources. It sees the pull request description, the diff, and the names of the commands you ran, but it has no tools and never sees command output. If a release-note entry has no matching evidence line in the review, the confidence score drops.

For every update, write a separate evidence line for each breaking change, upgrade note, and upgrade guide step in the release notes. Include entries that do not affect this repository. Name the entry, then state why it does not apply or what it changes here.

The kritika checkout has no git history, so only the head revision can render, as the `flate` skill explains.
