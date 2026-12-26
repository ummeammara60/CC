# Assignment 02: Multi-Tier Web Stack (Terraform + Nginx)

## Architecture
```mermaid
flowchart TD
  C[Client] -->|HTTPS 443| I[Internet Gateway]
  I --> N[Nginx proxy]
  N -->|HTTP 80 private| W1[web-1 primary]
  N -->|HTTP 80 private| W2[web-2 primary]
  N -->|HTTP 80 private| W3[web-3 backup]
```

## Prerequisites
AWS CLI, Terraform, AWS lab account, SSH key ~/.ssh/id_ed25519, region ap-southeast-1.

## Deployment
    cp terraform.tfvars.example terraform.tfvars
    terraform init && terraform validate
    terraform plan -out=assignment02.tfplan
    terraform apply assignment02.tfplan

## Networking
The VPC (aws_vpc.myapp_vpc) is created in root main.tf. Its id and default_route_table_id
are passed to modules/networking. The module manages the main route table with a
0.0.0.0/0 route to the Internet Gateway. The public subnet has no explicit association,
so it uses this main route table.

## Module inputs and outputs
| Module | Inputs | Outputs |
|---|---|---|
| networking | vpc_id, default_route_table_id, subnet_cidr_block, availability_zone, env_prefix, common_tags | vpc_id, subnet_id, igw_id, route_table_id |
| security | vpc_id, env_prefix, my_ip, common_tags | nginx_sg_id, backend_sg_id |
| webserver | env_prefix, instance_name, instance_type, ami_id, availability_zone, subnet_id, security_group_id, public_key, script_path, instance_suffix, common_tags | instance_id, public_ip, private_ip |

## Security groups
| Group | Inbound | Outbound |
|---|---|---|
| Nginx | 22 from Codespace /32; 80, 443 from anywhere | all |
| Backend | 22 from Codespace /32; 80 from Nginx SG only | all |

## Backend configuration
web-1 and web-2 are primaries, web-3 is backup (max_fails=1, fail_timeout=5s).
Private IPs are set manually in the upstream block of /etc/nginx/nginx.conf.
Task 6: scripts/task6-nginx.sh (error pages, 5 req/s, burst 5, HTTP 429).
Health check: scripts/backend-health-check.sh, every 30 seconds.

## Tests
HTTPS with the copied certificate, load balancing on /backend-check, cache MISS/HIT on /,
failover by stopping httpd, redirect, headers, custom 404/502, rate limit, health log.

## Logs
/var/log/nginx/access.log, /var/log/nginx/error.log, /var/log/backend-health.log,
/var/log/cloud-init-output.log

## Troubleshooting
502: check upstream private IPs, backend security group and httpd.
TLS error: copy the certificate again from the current instance.
SSH timeout: Codespace IP changed; run terraform apply again.

## Failover proof and limitation
The backup test shows web-3 serves traffic only when both primaries are unavailable.
The single Nginx proxy and single Availability Zone remain single points of failure.
