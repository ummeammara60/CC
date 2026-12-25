# AWS Resource Inventory and Compliance Dashboard

## 1. Overview and architecture
```mermaid
flowchart LR
  U[Browser: my IP only] -->|80 to 301, 443| D[cc-project1-dashboard: Nginx + cron]
  subgraph VPC["VPC 10.20.0.0/16, public subnet 10.20.1.0/24"]
    D -->|HTTP 80 health| M1[managed-1]
    D -->|HTTP 80 health| M2[managed-2]
  end
  D -->|read-only IAM role| API[EC2 Describe API]
  A[Control VM: Terraform + Ansible] -->|SSH 22| D
  A -->|SSH 22| M1
  A -->|SSH 22| M2
```

## 2. Prerequisites and deployment
Ubuntu with Terraform, AWS CLI, Ansible, boto3 and jq; run `aws configure`, then `./deploy.sh`. Import `~/.cc-certs/ca.crt` into the client trust store.

Folders: `terraform/` infrastructure, `ansible/` configuration, `scripts/` collector and checks, `dashboard/` web pages, `reports/` generated reports (ignored), `screenshots/` evidence, `docs/` notes, `report/` PDF.

## 3. Terraform
Variables: region, project, environment, owner, managed_count, my_ip, public_key_path. Modules: network, compute. Outputs: VPC, subnet, SG and instance IDs, dashboard IP. State is local and never committed.

## 4. Ansible and Bash
Dynamic aws_ec2 inventory, roles baseline and dashboard, collect-inventory.sh and check-compliance.sh.

## 5. Verification
See screenshots/ in task order, including PASS, FAIL, PASS.

## 6. Security and limitations
SSH and web limited to my IP, read-only IAM role, no keys in Git. Limitations: local state, SSH host key checking off, lab CA, single subnet, my IP may change.

## 7. Troubleshooting and recovery
IP changed: run `./deploy.sh`. Collector log: /var/log/cc-collect.log. Nginx: `sudo nginx -t`. Restore hosts: `./deploy.sh ansible`.

## 8. Cost and cleanup
Run `./deploy.sh destroy`, then verify with AWS CLI.

## Team
- Umme Ammara Chaudhary (FA24B1-SE-060)
- Sara Ajmal (FA24B1-SE-030)
- Tayyaba Noor (FA24B1-SE-068)
