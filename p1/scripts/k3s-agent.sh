#!/bin/bash

# retrieve controller ip given in the Vagrantfile args
CONTROLLER_IP=$1
echo $CONTROLLER_IP

# Wait for token file
echo "Waiting for controller token..."
while [ ! -s /vagrant/token ]; do
    sleep 2
done


# retrieve controller token from shared folder
TOKEN=$(cat /vagrant/token)
echo $TOKEN

# Wait for the API server to be reachable
echo "Waiting for controller API server..."
while ! curl -sk https://$CONTROLLER_IP:6443/ping > /dev/null 2>&1; do
    sleep 3
done

# install k3s and give it controller ip along with controller token
curl -sfL https://get.k3s.io | K3S_TOKEN=$TOKEN K3S_URL=https://$CONTROLLER_IP:6443  INSTALL_K3S_EXEC="--node-ip=192.168.56.111" sh -
