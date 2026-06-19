#!/bin/bash

# download k3s
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--node-ip=192.168.56.110" sh -

echo "Waiting for kube to launch"
until kubectl get nodes &> /dev/null; do
  sleep 2
done

#apply to confs folder
kubectl apply -f /shared-confs

