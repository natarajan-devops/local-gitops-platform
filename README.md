# Local Multi-Environment GitOps Platform

A hands-on, zero-cost Kubernetes GitOps lab running locally on **Kind**, **ArgoCD**, **Kustomize**, and **GitHub Actions**.

## Why I Built This

Cloud-managed Kubernetes clusters get expensive fast when you just want to experiment with production patterns. I built this repository to simulate a realistic multi-environment delivery pipeline (`dev` and `prod`) right on my laptop, focusing on how GitOps actually works under the hood rather than hiding behind cloud abstractions.

## How It Works

1. **Local 3-Node Cluster (`Kind`):** Runs one control-plane node and two worker nodes inside Docker (`cluster/kind-config.yaml`) to mimic a multi-node cluster topology without cloud bills.
2. **Pull-Based Delivery (`ArgoCD`):** Instead of pushing deployments from CI with cluster admin credentials, ArgoCD runs inside the cluster, watches this repository, and reconciles live state using the **App-of-Apps** pattern (`root-apps` -> `podinfo-dev`, `podinfo-prod`).
3. **Environment Overlays (`Kustomize`):** A single shared base (`apps/podinfo/base`) defines the workload once, while lightweight overlays customize each environment (`app-dev` runs 1 replica; `app-prod` runs 2 replicas).
4. **Automated Drift Recovery:** With `selfHeal: true` enabled, any manual change made directly via `kubectl` (like scaling down `prod` replicas) gets caught and reverted automatically by ArgoCD within seconds.
5. **CI Manifest Validation (`GitHub Actions`):** Every push or pull request to `main` renders both Kustomize overlays and checks them with `kubeconform` so broken YAML never reaches the cluster.

## Engineering Notes & Real-World Hurdles

- **Bypassing the 256 KB Annotation Limit:** Installing ArgoCD's `ApplicationSet` CRD with standard `kubectl apply` fails because `last-applied-configuration` exceeds Kubernetes' 262,144-byte annotation cap. Using `kubectl apply --server-side --force-conflicts` moves field tracking to the API server and avoids the limit cleanly.
- **Zero-Secret CI/CD:** GitHub Actions only validates manifests, it never needs a `kubeconfig` or cluster access, keeping the cluster boundary locked down.

## Project Structure

```text
.
├── .github/workflows/       # CI checks (Kustomize build + kubeconform)
├── apps/podinfo/
│   ├── base/                # Shared Deployment and Service manifests
│   └── overlays/
│       ├── dev/             # app-dev namespace (1 replica)
│       └── prod/            # app-prod namespace (2 replicas)
├── cluster/
│   ├── apps/                # Child ArgoCD Application manifests
│   ├── bootstrap/           # Root App-of-Apps entry point
│   └── kind-config.yaml     # 3-node Kind cluster definition
└── Makefile                 # Shortcuts for cluster lifecycle commands
```

## Running It Locally

1. **Provision the cluster and install ArgoCD:**
   - `kind create cluster --name gitops-platform --config cluster/kind-config.yaml`
   - `kubectl create namespace argocd`
   - `kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml`

2. **Apply the root App-of-Apps manifest:**
   - `kubectl apply -f cluster/bootstrap/root-app.yaml`

3. **Verify sync status and workload pods:**
   - `kubectl get applications -n argocd`
   - `kubectl get pods -n app-dev -n app-prod`
