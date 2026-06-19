#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok()   { echo -e "${GREEN}[OK]${NC}    $1"; }
warn() { echo -e "${YELLOW}[INSTALL]${NC} $1"; }
fail() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# ─── CHECK FOR TOOLS ────────────────────────────────────────────────────────

if command -v curl &>/dev/null; then
    ok "curl already installed ($(curl --version | head -1))"
else
    warn "Installing curl..."
    sudo apt-get update -qq && sudo apt-get install -y curl
    ok "curl installed"
fi

if command -v docker &>/dev/null; then
    ok "Docker already installed ($(docker --version))"
else
    warn "Installing Docker..."
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker "$USER"
    ok "Docker installed — NOTE: log out and back in for group changes to take effect"
fi

if command -v kubectl &>/dev/null; then
    ok "kubectl already installed ($(kubectl version --client 2>/dev/null | head -1))"
else
    warn "Installing kubectl..."
    KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
    curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" -o /tmp/kubectl
    chmod +x /tmp/kubectl
    sudo mv /tmp/kubectl /usr/local/bin/kubectl
    ok "kubectl installed (${KUBECTL_VERSION})"
fi

if command -v k3d &>/dev/null; then
    ok "k3d already installed ($(k3d version | head -1))"
else
    warn "Installing k3d..."
    curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
    ok "k3d installed ($(k3d version | head -1))"
fi

echo ""
echo "─────────────────────────────────────"
echo "  All tools are ready"
echo "─────────────────────────────────────"

# ─── K3D SETUP ──────────────────────────────────────────────────────────────

if k3d cluster list | grep -q "IoT-Cluster"; then
    ok "Cluster already exists, skipping..."
else
    warn "Creating K3d cluster..."
    k3d cluster create IoT-Cluster --api-port 6767 -p "8080:80@loadbalancer" -p "8443:443@loadbalancer" -p "8888:4242@loadbalancer"
    ok "Successfully created cluster"
fi

# ─── NAMESPACES ─────────────────────────────────────────────────────────────

kubectl get namespace argocd &>/dev/null && ok "Namespace argocd already exists, skipping..." || kubectl create namespace argocd
kubectl get namespace dev    &>/dev/null && ok "Namespace dev already exists, skipping..."    || kubectl create namespace dev
ok "Namespaces ready"

# ─── ARGO CD SETUP ──────────────────────────────────────────────────────────

warn "Deploying ArgoCD..."
kubectl apply -n argocd --server-side --force-conflicts \
    -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd patch svc argocd-server -p '{"spec": {"type": "LoadBalancer"}}'


warn "Waiting for ArgoCD to be ready..."
kubectl wait deployment argocd-server -n argocd \
    --for=condition=Available=True --timeout=120s

PWD_ARGOCD=$(kubectl -n argocd get secret argocd-initial-admin-secret \
    -o jsonpath="{.data.password}" | base64 -d)
ok "ArgoCD deployed successfully!"

# ─── ARGO APP SETUP ─────────────────────────────────────────────────────────

warn "Deploying Argo App..."
kubectl apply -n argocd -f ../confs/app.yaml
ok "Argo App deployed successfully!"

# ─── SUMMARY ────────────────────────────────────────────────────────────────

echo ""
ok "----- ArgoCD Credentials -----"
ok "User     : admin"
ok "Password : $PWD_ARGOCD"
ok "----- Access -----"
ok "ArgoCD UI  : https://localhost:8443"
ok "Application: http://localhost:8888"
