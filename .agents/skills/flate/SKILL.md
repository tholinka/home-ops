---
name: flate
description: Use when rendering, diffing, or testing Flux Kustomizations and HelmReleases in this repository with flate. Covers offline rendering with flate-supply.yaml, diffing with git history, namespace builds without git history, and interpreting flate output.
---

# Rendering Flux manifests with flate

If a chart version or `HelmRelease` values change, render the `HelmRelease` from the repository root with this repository's values. Always pass `--path kubernetes/apps` because Flux generates the app artifacts from that directory, and a narrower path reports missing artifacts. Always pass `--supply flate-supply.yaml` so `flate` has the synthetic secrets it needs for offline rendering.

## Rendering with git history

If git history is present, diff the full tree against the base branch so `flate` renders the base from Git objects:

```sh
flate diff all --base origin/main --path kubernetes/apps --supply flate-supply.yaml --skip-kinds=Secret --no-progress -o diff
```

By default, `flate` skips both Secrets and CRDs. Passing `--skip-kinds=Secret` skips only Secrets so CRDs stay in the diff. Do not narrow `flate diff` with `-n`. The `-n` flag can print nothing and exit `0` even when a real change exists.

## Rendering without git history

If git history is missing, as in a kritika checkout, build the head revision for the `HelmRelease` namespace alone:

```sh
flate build all -n <namespace> --path kubernetes/apps --supply flate-supply.yaml --no-progress
```

A namespace that matches no resources also exits `0`. To make sure that the `HelmRelease` rendered, run `flate test` and look for `✓` next to its name:

```sh
flate test -n <namespace> --path kubernetes/apps --supply flate-supply.yaml --no-progress
```

If you need to inspect a CRD schema, add `--only-kinds=CustomResourceDefinition` to `flate build`. If that output is too large, read the CRD upstream at the new tag instead.

## Reading the output

A namespace build renders every app in that namespace, and any single failure causes a non-zero exit status. `stderr` names the `HelmRelease` that failed, while the other apps still render. Report a failure as a finding on the changed line only when the pull request caused it, such as a value that fails the chart schema or a template error on this repository's values. Ignore failures in untouched apps or temporary source fetch errors.

A successful render is an offline approximation of cluster state. Secrets are omitted, patches from a parent Flux `Kustomization` are not applied, and templates that inspect Kubernetes capabilities see the bundled version in `flate` rather than the live cluster version. Even with those limits, take label values, resource names, and ports from the rendered output rather than reading raw chart templates. If the full output is too long, filter it with `--only-kinds <kind>`. If only the head revision renders, find the base values from upstream or from the names that this repository already references.
