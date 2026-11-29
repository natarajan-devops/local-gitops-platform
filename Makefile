CLUSTER_NAME := gitops-platform

.PHONY: up bootstrap status down

up:
	kind create cluster --name $(CLUSTER_NAME) --config cluster/kind-config.yaml
	kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
	kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
	kubectl wait --for=condition=available deployment/argocd-server -n argocd --timeout=180s

bootstrap:
	kubectl apply -f cluster/bootstrap/root-app.yaml

status:
	@echo "ArgoCD UI Password:"
	@kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo ""
	@echo "Run: kubectl port-forward svc/argocd-server -n argocd 8080:443"

down:
	kind delete cluster --name $(CLUSTER_NAME)
