#!/usr/bin/env bash
# ./deploy.sh (build all) | ./deploy.sh ansible | ./deploy.sh destroy
set -euo pipefail
cd "$(dirname "$0")"
KEY=~/.ssh/cc_project1
CERTS=~/.cc-certs
[[ -f $KEY ]] || ssh-keygen -t ed25519 -N '' -f $KEY
export TF_VAR_my_ip=$(curl -s https://checkip.amazonaws.com)
export AWS_DEFAULT_REGION=ap-south-1

if [[ ${1:-} == destroy ]]; then
  terraform -chdir=terraform destroy -auto-approve
  exit
fi
if [[ ${1:-} != ansible ]]; then
  terraform -chdir=terraform init
  terraform -chdir=terraform fmt -check -recursive
  terraform -chdir=terraform validate
  terraform -chdir=terraform plan -out=tfplan
  terraform -chdir=terraform apply tfplan
fi
IP=$(terraform -chdir=terraform output -raw dashboard_public_ip)

mkdir -p $CERTS && chmod 700 $CERTS
[[ -f $CERTS/ca.crt ]] || openssl req -x509 -newkey rsa:2048 -nodes -days 800 -subj "/CN=CC Lab CA" -keyout $CERTS/ca.key -out $CERTS/ca.crt
if ! openssl x509 -in $CERTS/server.crt -noout -checkip "$IP" 2>/dev/null | grep -q "does match"; then
  openssl req -newkey rsa:2048 -nodes -subj "/CN=$IP" -keyout $CERTS/server.key -out $CERTS/server.csr
  openssl x509 -req -in $CERTS/server.csr -CA $CERTS/ca.crt -CAkey $CERTS/ca.key -CAcreateserial -days 300 -out $CERTS/server.crt \
    -extfile <(printf 'subjectAltName=IP:%s\nextendedKeyUsage=serverAuth' "$IP")
fi
(cd ansible && ansible-playbook site.yml)
echo "Dashboard: http://$IP"
