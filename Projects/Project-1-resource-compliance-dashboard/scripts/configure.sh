#!/usr/bin/env bash
# Terraform runs this after the servers are ready: certificate + Ansible
set -euo pipefail
cd "$(dirname "$0")/.."
IP=$1
CERTS=~/.cc-certs
mkdir -p $CERTS && chmod 700 $CERTS
[[ -f $CERTS/ca.crt ]] || openssl req -x509 -newkey rsa:2048 -nodes -days 800 -subj "/CN=CC Lab CA" -keyout $CERTS/ca.key -out $CERTS/ca.crt
openssl req -newkey rsa:2048 -nodes -subj "/CN=$IP" -keyout $CERTS/server.key -out $CERTS/server.csr
openssl x509 -req -in $CERTS/server.csr -CA $CERTS/ca.crt -CAkey $CERTS/ca.key -CAcreateserial -days 300 -out $CERTS/server.crt \
  -extfile <(printf 'subjectAltName=IP:%s\nextendedKeyUsage=serverAuth' "$IP")
cd ansible
ansible-playbook site.yml
