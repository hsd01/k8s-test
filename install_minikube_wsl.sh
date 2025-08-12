#!/bin/bash

# Stop execution if any command fails
set -e

echo "============================================================"
echo "Prerequisites:"
echo  
echo "1 Windows 10/11 with WSL2 enabled."
echo "2 Ubuntu 22.04 or 24.04 installed via WSL."
echo "3 Virtualization must be enabled in BIOS."
echo "4 Minimum 2 CPUs, 4GB RAM."
echo  
echo "============================================================"
echo "Minikube Installation Script for WSL2 - Ubuntu"
echo "============================================================"
echo  
# ------------------------------------------------------------
# Step 1: Update system packages
# ------------------------------------------------------------
echo "[1/11] Updating system packages..."
sudo apt update -y && sudo apt upgrade -y

# ------------------------------------------------------------
# Step 2: Install containerd (required runtime)
#         containerd is a lightweight container runtime. It runs and manages containers on a host system.
#         It acts as the engine behind the scenes that actually starts, stops, pulls, and deletes containers. It’s used by Kubernetes (via CRI) and also by Docker internally.
# ------------------------------------------------------------
echo "[2/11] Installing containerd..."
sudo apt install -y containerd

# ------------------------------------------------------------
# Step 3: Manually install CNI plugins (for pod networking)
#         CNI stands for Container Network Interface. CNI plugins are small programs that configure networking for containers.
#         When Kubernetes creates a Pod, it needs to assign a network IP, set up routing, DNS, etc. CNI plugins handle this networking setup.
# ------------------------------------------------------------
echo "[3/11] Installing CNI plugins..."
CNI_VERSION="v1.4.0"
curl -LO "https://github.com/containernetworking/plugins/releases/download/${CNI_VERSION}/cni-plugins-linux-amd64-${CNI_VERSION}.tgz"
sudo mkdir -p /opt/cni/bin
sudo tar -C /opt/cni/bin -xzf "cni-plugins-linux-amd64-${CNI_VERSION}.tgz"
rm "cni-plugins-linux-amd64-${CNI_VERSION}.tgz"

# ------------------------------------------------------------
# Step 4: Ensure /etc/cni/net.d directory exists
# ------------------------------------------------------------
echo "[4/11] Creating CNI config directory..."
sudo mkdir -p /etc/cni/net.d

# ------------------------------------------------------------
# Step 5: Install crictl (Container Runtime Interface CLI)
#         crictl is a CLI tool to interact with container runtimes (like containerd) using Kubernetes' CRI (Container Runtime Interface) API.
#         Kubernetes doesn't use Docker commands directly—it talks to container runtimes using CRI. crictl is the tool to debug and inspect running containers, pods, images, etc., at a low level.
# ------------------------------------------------------------
echo "[5/11] Installing crictl..."
CRICTL_VERSION="v1.30.0"
curl -LO "https://github.com/kubernetes-sigs/cri-tools/releases/download/${CRICTL_VERSION}/crictl-${CRICTL_VERSION}-linux-amd64.tar.gz"
sudo tar zxvf "crictl-${CRICTL_VERSION}-linux-amd64.tar.gz" -C /usr/local/bin
rm "crictl-${CRICTL_VERSION}-linux-amd64.tar.gz"

# ------------------------------------------------------------
# Step 6: Install Minikube
#         Minikube is a tool to run a single-node Kubernetes cluster locally on your laptop or WSL/Linux machine.
#         For learning, development, and testing Kubernetes apps without needing a full cloud setup. It creates a cluster with Kubernetes pre-installed.
# ------------------------------------------------------------
echo "[6/11] Downloading and installing Minikube..."
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install -o root -g root -m 0755 minikube-linux-amd64 /usr/local/bin/minikube
rm minikube-linux-amd64

# ------------------------------------------------------------
# Step 7: Install kubectl (Kubernetes CLI)
#		  kubectl is the official CLI tool for Kubernetes.
# 		  It lets you interact with your cluster—deploy apps, check logs, manage resources, scale services, and more.
# ------------------------------------------------------------
echo "[7/11] Downloading and installing kubectl..."
KUBECTL_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)
curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm kubectl

# ------------------------------------------------------------
# Step 8: Enable Minikube for non-root users
# ------------------------------------------------------------
echo "[8/11] Setting Minikube for non-root user..."
export CHANGE_MINIKUBE_NONE_USER=true

# ------------------------------------------------------------
# Step 9: Start Minikube using 'none' driver and containerd
# ------------------------------------------------------------
echo "[9/11] Starting Minikube (containerd + none driver)..."
sudo -E minikube start --driver=none --container-runtime=containerd

# ------------------------------------------------------------
# Step 10: Fix file ownership for .kube and .minikube
# ------------------------------------------------------------
echo "[10/11] Fixing ownership of .kube and .minikube..."
if [ -d /root/.kube ] && [ ! -d "$HOME/.kube" ]; then
    sudo mv /root/.kube "$HOME/"
fi
if [ -d /root/.minikube ] && [ ! -d "$HOME/.minikube" ]; then
    sudo mv /root/.minikube "$HOME/"
fi
sudo chown -R $USER:$USER "$HOME/.kube" "$HOME/.minikube"


# ------------------------------------------------------------
# Step 11: Set kubectl context to Minikube
# ------------------------------------------------------------
echo "[11/11] Setting kubectl context..."
kubectl config use-context minikube || true

# ------------------------------------------------------------
# Final Verification
# ------------------------------------------------------------
echo "============================================================"
echo "Minikube Installation Completed Successfully!"
echo "============================================================"
kubectl get nodes

echo "============================================================"
#Check Minikube Status
minikube status
