set default-list
set default-script
set quiet
set script-interpreter := ['bash', '-euo', 'pipefail']
set shell := ['bash', '-euo', 'pipefail', '-c']

[doc('Apply local Flux Kustomization')]
apply-ks ns ks:
    just kube render-local-ks "{{ ns }}" "{{ ks }}" | kubectl apply --server-side --force-conflicts --field-manager=kustomize-controller -f -

[doc('Replace kubeconfig with cert-based auth')]
auth-cert:
    just log info "Running stage..." "stage" "$(basename $0)"

    if ! just talos topf kubeconfig > ~/.kube/config; then
        just log fatal "Failed to fetch kubeconfig" "stage" "$(basename $0)"
        exit 1
    fi

[doc('Replace kubeconfig with OIDC auth')]
auth-oidc:
    just log info "Running stage..." "stage" "$(basename $0)"

    ca=""
    if command -v op &>/dev/null && [[ -n "$(op account list 2>/dev/null)" ]]; then
        ca=$(op read op://home-ops/talos/certs_k8s_crt </dev/null 2>/dev/null || true)
    fi
    if [[ -z "${ca}" ]]; then
        read -rp "Paste base64 cluster public CA public cert (op://home-ops/talos/certs_k8s_crt): " ca
    fi
    if [[ -z "${ca}" ]]; then
        just log fatal "Cluster CA public certificate is required" "stage" "$(basename $0)"
        exit 1
    fi

    mkdir -p ~/.kube
    cat <<EOF > ~/.kube/config
    apiVersion: v1
    kind: Config
    clusters:
      - name: kubernetes
        cluster:
          server: https://cluster.servers.internal:6443
          certificate-authority-data: ${ca}
    contexts:
      - name: admin@kubernetes
        context:
          cluster: kubernetes
          user: admin@kubernetes
    current-context: admin@kubernetes
    users:
      - name: admin@kubernetes
        user:
          exec:
            apiVersion: client.authentication.k8s.io/v1beta1
            command: kubectl
            args:
              - oidc-login
              - get-token
              - --oidc-issuer-url=https://auth.tholinka.dev
              - --oidc-client-id=kubernetes
              - --oidc-extra-scope=email
              - --oidc-extra-scope=groups
            interactiveMode: IfAvailable
    EOF
    chmod 600 ~/.kube/config

[doc('Browse a PVC')]
browse-pvc ns claim:
    kubectl browse-pvc -n {{ ns }} -i mirror.gcr.io/alpine:latest {{ claim }}

[doc('Delete local Flux Kustomization')]
delete-ks ns ks:
    just kube render-local-ks "{{ ns }}" "{{ ks }}" | kubectl delete -f -

[doc('Open a shell on a node')]
node-shell node:
    kubectl debug node/{{ node }} -n default -it --image="mirror.gcr.io/alpine:latest" --profile sysadmin
    kubectl delete pod -n default -l app.kubernetes.io/managed-by=kubectl-debug

[doc('Prune pods in Failed, Pending, or Succeeded state')]
prune-pods:
    for phase in successful; do
        kubectl delete jobs --all-namespaces --field-selector status."$phase"=1 --ignore-not-found=true
    done

    for phase in Failed Pending Succeeded; do
        kubectl delete pods -A --field-selector status.phase="$phase" --ignore-not-found=true
    done

[arg('resource', pattern='hr|ks|gitrepo|ocirepo|es')]
[doc('Sync a resource')]
sync resource:
    kubectl get {{ resource }} --no-headers -A | while read -r ns name _; do
        kubectl -n "$ns" annotate --field-manager flux-client-side-apply --overwrite {{ resource }} "$name" \
            "force-sync=$(date +%s)" \
            "reconcile.fluxcd.io/requestedAt=$(date +%s)" \
            "reconcile.fluxcd.io/forceAt=$(date +%s)"
    done

[doc('View a secret')]
view-secret ns secret:
    kubectl view-secret -n {{ ns }} {{ secret }}

[private]
render-local-ks ns ks:
    flate build ks --namespace "{{ ns }}" --output yaml "{{ ks }}"
