#!/bin/bash

# Exit the script if any command fails
set -e

echo "Step 1: Stopping containerd and kubelet services if they are running"
sudo systemctl stop containerd 2>/dev/null || true
sudo systemctl stop kubelet 2>/dev/null || true

echo "Step 2: Deleting Minikube cluster if it exists"
export CHANGE_MINIKUBE_NONE_USER=true

if command -v minikube >/dev/null 2>&1; then
    echo "Running 'minikube delete' (errors will be logged quietly)..."
    sudo -E minikube delete > /tmp/minikube-delete.log 2>&1 || \
      echo "Warning: Minikube deletion failed with minor issues. Check /tmp/minikube-delete.log if needed."
else
    echo "Minikube binary not found. Skipping cluster deletion"
fi

echo "Note: Some errors (like containerd socket issues) are expected in WSL and can be ignored safely."

echo "Step 3: Removing Minikube and kubectl binaries"
sudo rm -f /usr/local/bin/minikube
sudo rm -f /usr/local/bin/kubectl

echo "Step 4: Removing Kubernetes and Minikube configuration directories"
sudo rm -rf ~/.kube ~/.minikube
sudo rm -rf /root/.kube /root/.minikube
sudo rm -rf /etc/kubernetes /var/lib/minikube

# Function to unmount and forcefully clean a directory
clean_dir() {
    DIR=$1

    echo "Cleaning directory: $DIR"

if mountpoint -q "$DIR"; then
    echo "Attempting to unmount $DIR"
    if sudo umount "$DIR"; then
        echo "Unmounted $DIR successfully"
    else
        echo "$DIR is busy, identifying and killing blocking processes"
        if grep -qi microsoft /proc/version; then
            echo "WSL detected – skipping force-kill to prevent terminal crash."
            echo "Please manually clean $DIR after stopping any running containers."
            return
        fi
        sudo lsof +f -- "$DIR" || true
        sudo fuser -km "$DIR" || true
        sudo umount "$DIR" || true
    fi
fi

    echo "Removing $DIR"
    sudo rm -rf "$DIR"
}

# Step 5: Clean container-related data directories
echo "Step 5: Cleaning container-related data directories"
clean_dir /var/lib/kubelet
clean_dir /var/lib/docker
clean_dir /var/lib/containerd

echo "Step 6: Removing CNI network configuration directories"
sudo rm -rf /opt/cni /etc/cni

echo "Step 7: Removing kubelet systemd configuration files"
sudo rm -rf /etc/systemd/system/kubelet.service.d
sudo rm -f /etc/systemd/system/kubelet.service

echo "Step 8: Removing crictl binary if installed"
sudo rm -f /usr/local/bin/crictl

echo "Step 9: Removing Juju temporary lock files if any exist"
sudo rm -f /tmp/juju-* 2>/dev/null || true

echo "Step 10: Reloading systemd configuration and removing unused packages"
sudo systemctl daemon-reexec || true
sudo systemctl daemon-reload || true
sudo apt autoremove -y

echo "Uninstallation complete. System is now clean for a fresh Minikube installation."
