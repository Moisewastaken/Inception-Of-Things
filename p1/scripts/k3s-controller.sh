#!/bin/bash

# download k3s
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--node-ip=192.168.56.110" sh -


echo "Waiting for node token..."
while [ ! -s /var/lib/rancher/k3s/server/node-token ]; do
    sleep 2
done

# retrieve the required token
TOKEN=$(sudo cat /var/lib/rancher/k3s/server/node-token)

# store it into a file
echo $TOKEN > /vagrant/token

# make vagrant has the rights to read config
sudo chmod 777 /etc/rancher/k3s/k3s.yaml
