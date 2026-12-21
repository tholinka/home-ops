# cloudnative-pg cluster

Kustomize overlay for a CloudNativePG cluster (`postgres-${APP}`) with S3 backups/recovery (`ObjectStore`, `ScheduledBackup`, S3 credentials, `barman-cloud` WAL archiving, and `bootstrap.recovery`).

It builds on the `../cluster-nobackup` base, which can also be used directly for a local-only cluster without backups/recovery (bootstraps via `initdb`).

## Variables to set

```yaml
dependsOn:
  - name: cnpg-crds
    namespace: database
postBuild:
  substitute:
    APP: cluster # required — cluster is named postgres-${APP}
  substituteFrom:
    # Required for backup/restore (not needed for cluster-nobackup):
    #   S3_POSTGRES_STORAGE: https://s3.url
    #   S3_POSTGRES_BUCKET: postgres
    # Provided by cnpg-crds (along with the shared postgres-cluster-client-ca secret).
    - kind: Secret
      name: cnpg-objectstore-substitute
      optional: false
```

## HealthChecks

```yaml
healthChecks:
  - apiVersion: &postgresVersion postgresql.cnpg.io/v1
    kind: &postgresKind Cluster
    name: postgres-APPNAME
    namespace: *namespace
healthCheckExprs:
  - apiVersion: *postgresVersion
    kind: *postgresKind
    current: status.conditions.filter(e, e.type == 'Ready').all(e, e.status == 'True')
```

## Targeting a cluster from an app

Apps using `components/cnpg/app` or `components/cnpg/app-template` default to `cluster` (`postgres-cluster`). Set `DATABASE_CLUSTER` in `postBuild.substitute` to target another cluster:

```yaml
postBuild:
  substitute:
    APP: *app
    DATABASE_CLUSTER: nobackup # default: cluster (targets postgres-${DATABASE_CLUSTER})
```
