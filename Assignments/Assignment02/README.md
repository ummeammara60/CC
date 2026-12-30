# Assignment 02: Deploy a Multi-Tier Web Stack with Terraform and Nginx

**Deadline:** 30 December 2026  
**Total marks:** 100  
**Execution environment:** Your GitHub Codespace and assigned AWS lab account  
**Submission repository:** `CC`  
**Submission directory:** `Assignments/Assignment02`  
**Screenshot directory:** `Assignments/Assignment02/screenshots`

Create a VPC in root `main.tf` and use a networking module for the public subnet, Internet Gateway, and default route table. Provision four EC2 instances with Terraform. Configure one Nginx instance to terminate HTTPS, distribute requests between two Apache backends, cache responses, and send traffic to a third backend if both primaries are unavailable. Add custom error pages, request rate limiting, and automated backend health checks before cleanup.

```text
CC/
└── Assignments/
    └── Assignment02/
        ├── README.md
        ├── Assignment02_Solution.pdf
        ├── project/                 # Terraform, scripts, and your project README
        └── screenshots/             # Required and any attempted bonus evidence
```

## Assignment Objective

- Create and tag a VPC in the root configuration. Use Terraform modules to configure its public subnet, Internet Gateway, default route table, security groups, and EC2 instances.
- Bootstrap Apache and Nginx with EC2 User Data and identify each backend using IMDSv2.
- Verify HTTPS, load balancing, caching, and backend failover independently.
- Configure custom error pages, rate limiting, and backend health monitoring.
- Record evidence and destroy the AWS resources after testing.

```mermaid
flowchart TD
    client["Client"]
    subgraph vpc["Assignment VPC"]
        igw["Internet Gateway"]
        subgraph subnet["Public subnet using the VPC main route table"]
            proxy["Nginx proxy"]
            proxy -->|"Private HTTP 80"| web1["web-1 primary"]
            proxy -->|"Private HTTP 80"| web2["web-2 primary"]
            proxy -->|"Private HTTP 80"| web3["web-3 backup"]
        end
    end
    client -->|"HTTPS 443"| igw
    igw --> proxy
```

This exercises **backend failover**. The single proxy and single Availability Zone are still single points of failure.

## Prerequisites

- An existing `CC` GitHub repository and Linux Codespace. Follow [Lab 10, Task 1](../../Labs/Lab10/README.md#task-1-set-up-github-cli-and-connect-to-a-codespace).
- AWS CLI and Terraform in your Codespace, following [Lab 10, Task 2](../../Labs/Lab10/README.md#task-2-install-aws-cli-and-terraform-and-configure-the-aws-provider).
- Permission in your assigned AWS lab account to provision and remove this stack.
- Use [Asia Pacific (Singapore)](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html), `ap-southeast-1`, with subnet Availability Zone `ap-southeast-1a`. Use Amazon Linux 2023 x86-64 on all four EC2 instances.

## Task List

- [Screenshot Rules](#screenshot-rules)
- [Required Screenshot Filenames](#required-screenshot-filenames)
- [Getting Started](#getting-started)
- [Task 1: Organize the Terraform Project and Configure Networking](#task-1-organize-the-terraform-project-and-configure-networking)
- [Task 2: Create and Reuse the EC2 Webserver Module](#task-2-create-and-reuse-the-ec2-webserver-module)
- [Task 3: Prepare the Apache and Nginx User Data Scripts](#task-3-prepare-the-apache-and-nginx-user-data-scripts)
- [Task 4: Deploy and Verify the AWS Infrastructure](#task-4-deploy-and-verify-the-aws-infrastructure)
- [Task 5: Configure and Test Nginx](#task-5-configure-and-test-nginx)
- [Task 6: Configure Error Pages, Rate Limits, and Health Monitoring](#task-6-configure-error-pages-rate-limits-and-health-monitoring)
- [Task 7: Document the Project and Remove the AWS Resources](#task-7-document-the-project-and-remove-the-aws-resources)
- [Grading Rubric](#grading-rubric)
- [Troubleshooting](#troubleshooting)
- [Summary](#summary)
- [Final Submission Checklist](#final-submission-checklist)
- [Submission](#submission)
- [Official References](#official-references)

---

## Screenshot Rules

1. Save PNG screenshots in `Assignments/Assignment02/screenshots/` using the exact filenames below.
2. For terminal evidence, show your Codespace or EC2 prompt, the command, and its relevant output. For browser evidence, show the page and address bar. Show the Singapore region for AWS Console screenshots.
3. Capture your own work and keep the images readable and unedited. Add a short caption to each screenshot in your PDF.
4. Keep AWS credentials, passwords, tokens, private keys, and Terraform state out of screenshots, the PDF, and Git.
5. Capture the evidence for all seven tasks.

### Required Screenshot Filenames

Save all **61 required screenshots** in `Assignments/Assignment02/screenshots/`. Use the exact filenames below.

```text
assignment_part1_project_structure.png
assignment_part1_gitignore.png
assignment_part1_variables_tf.png
assignment_part1_terraform_tfvars.png
assignment_part1_networking_module_main.png
assignment_part1_networking_module_outputs.png
assignment_part1_security_module.png
assignment_part1_security_groups_console.png
assignment_part1_locals_tf.png
assignment_part2_webserver_module_variables.png
assignment_part2_webserver_module_main.png
assignment_part2_webserver_module_outputs.png
assignment_part2_main_tf_modules.png
assignment_part3_apache_script.png
assignment_part3_backend_webpage.png
assignment_part3_nginx_script.png
assignment_part3_nginx_default_page.png
assignment_part4_ssh_keygen.png
assignment_part4_terraform_init.png
assignment_part4_terraform_validate.png
assignment_part4_terraform_plan.png
assignment_part4_terraform_apply.png
assignment_part4_terraform_output.png
assignment_part4_outputs_json.png
assignment_part4_aws_vpc.png
assignment_part4_aws_subnet.png
assignment_part4_aws_security_groups.png
assignment_part4_aws_instances.png
assignment_part5_ssh_nginx.png
assignment_part5_nginx_conf_updated.png
assignment_part5_nginx_test.png
assignment_part5_nginx_restart.png
assignment_part5_ssl_warning.png
assignment_part5_web1_response.png
assignment_part5_web2_response.png
assignment_part5_load_balancing_demo.png
assignment_part5_cache_miss.png
assignment_part5_cache_hit.png
assignment_part5_cache_directory.png
assignment_part5_access_log_cache.png
assignment_part5_web1_stopped.png
assignment_part5_web2_stopped.png
assignment_part5_backup_activated.png
assignment_part5_nginx_error_log.png
assignment_part5_services_restored.png
assignment_part5_ssl_certificate.png
assignment_part5_security_headers.png
assignment_part5_http_redirect.png
assignment_part5_error_log_analysis.png
assignment_part5_access_log_analysis.png
task6_custom_404.png
task6_custom_502.png
task6_rate_limit_config.png
task6_rate_limit_test.png
task6_health_check_script.png
task6_health_log.png
assignment_part6_readme.png
assignment_part6_terraform_destroy_prompt.png
assignment_part6_terraform_destroy_complete.png
assignment_part6_aws_instances_destroyed.png
assignment_part6_empty_state.png
```

## Getting Started

Use the Codespace for your existing `CC` repository for all Terraform and SSH commands unless a step names an EC2 instance. Put this handout under `Assignments/Assignment02`. Work in the `project/` subdirectory so your implementation README is separate from this handout. Verify the lab account and CLI region before planning:

```bash
aws sts get-caller-identity
aws configure get region
```

The lab expects `ap-southeast-1`. Configure the region in both your AWS CLI profile and Terraform provider.

---

## Task 1: Organize the Terraform Project and Configure Networking

**21 marks**

### Step 1.1: Set Up the Project Structure (4 marks)

From the root of your `CC` repository in the Codespace, create the assignment directories and work in `project/`:

```bash
mkdir -p Assignments/Assignment02/{project,screenshots}
cd Assignments/Assignment02/project
```

Create the following files. The `README.md` in `project/` documents your implementation. The assignment handout stays one directory above it.

```text
project/
├── README.md
├── .gitignore
├── main.tf                                      # VPC and module calls
├── variables.tf
├── outputs.tf
├── locals.tf
├── terraform.tfvars.example
├── modules/
│   ├── networking/{main.tf,variables.tf,outputs.tf}  # subnet, gateway, default route table
│   ├── security/{main.tf,variables.tf,outputs.tf}
│   └── webserver/{main.tf,variables.tf,outputs.tf}
└── scripts/
    ├── apache-setup.sh
    └── nginx-setup.sh
```

Add these entries to `project/.gitignore`. Keep `terraform.tfvars.example` and the Terraform provider lock file in Git.

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
*.tfvars
*.tfvars.json
*.pem
*.key
outputs.json
```

- Screenshot as `assignment_part1_project_structure.png` — show the files and module directories.
- Screenshot as `assignment_part1_gitignore.png` — show the ignore rules.

### Step 1.2: Define and Validate Variables (4 marks)

In `variables.tf`, define and describe `aws_region`, `availability_zone`, `ami_id`, `vpc_cidr_block`, `subnet_cidr_block`, `env_prefix`, `instance_type`, and `public_key` as strings. The SSH variable contains the path to the **public** key. Use the private key only with your SSH client in the Codespace.

Define `backend_servers` as a list of objects with string fields `name`, `suffix`, and `script_path`. Require the distinct names `web-1`, `web-2`, and `web-3`. Validate both CIDR strings and choose a subnet CIDR within the VPC CIDR. Define the `hashicorp/aws` and `hashicorp/http` required providers and use `region = var.aws_region` in the AWS provider block.

Use this as `terraform.tfvars.example`. Copy it to the ignored `terraform.tfvars` file for your own values. Choose a unique `env_prefix` for your lab stack.

```hcl
aws_region        = "ap-southeast-1"
availability_zone = "ap-southeast-1a"
ami_id            = "ami-05266976ec8b353b8"
vpc_cidr_block    = "10.0.0.0/16"
subnet_cidr_block = "10.0.10.0/24"
env_prefix        = "cc-a02"
instance_type     = "t3.micro"
public_key        = "~/.ssh/id_ed25519.pub"

backend_servers = [
  { name = "web-1", suffix = "1", script_path = "scripts/apache-setup.sh" },
  { name = "web-2", suffix = "2", script_path = "scripts/apache-setup.sh" },
  { name = "web-3", suffix = "3", script_path = "scripts/apache-setup.sh" }
]
```

The example uses the Amazon Linux 2023 x86-64 AMI from [CC Lab 12](../../Labs/Lab12/README.md). If the AMI is unavailable in your account, select a current Amazon Linux 2023 x86-64 AMI in Singapore and record its ID in your local variables file.

- Screenshot as `assignment_part1_variables_tf.png` — show types, descriptions, and CIDR validation.
- Screenshot as `assignment_part1_terraform_tfvars.png` — show the nonsecret regional and instance settings.

### Step 1.3: Build the Networking Module (4 marks)

Create the VPC as `aws_vpc.myapp_vpc` in root `main.tf`. Pass its `id` as `vpc_id` and its `default_route_table_id` to `modules/networking/`, along with the subnet CIDR, Availability Zone, and environment prefix.

- **VPC:** Use the configured CIDR and enable DNS support and DNS hostnames.
- **Public subnet:** Create it in the VPC using the configured subnet CIDR and Availability Zone. Set `map_public_ip_on_launch = true`.
- **Internet Gateway:** Attach it to the VPC using `var.vpc_id`.
- **Default route table:** Manage the VPC’s main route table with `aws_default_route_table` and `default_route_table_id = var.default_route_table_id`. Add `0.0.0.0/0` with the Internet Gateway ID as its target. The public subnet uses this table.

Tag the VPC, subnet, Internet Gateway, and route table using `env_prefix`.

Expose `vpc_id` from the module input and expose `subnet_id`, `igw_id`, and `route_table_id` from the module resources.

- Screenshot as `assignment_part1_networking_module_main.png` — show the module’s public subnet, Internet Gateway, and IPv4 default route.
- Screenshot as `assignment_part1_networking_module_outputs.png` — show all four outputs.

### Step 1.4: Build the Security Module (5 marks)

In `modules/security/`, take inputs for `vpc_id`, `env_prefix`, and `my_ip`. Pass `aws_vpc.myapp_vpc.id` as `vpc_id` so both security groups are in the same VPC as the subnet. Create and tag two security groups. Output their IDs as `nginx_sg_id` and `backend_sg_id`.

| Security group | Inbound SSH (TCP 22) | Inbound Web Traffic | Outbound |
| --- | --- | --- | --- |
| Nginx | Your Codespace egress IPv4 address as a `/32` | HTTP 80 and HTTPS 443 from `0.0.0.0/0` | Allow all |
| Apache backends | Your Codespace egress IPv4 address as a `/32` | HTTP 80 from the **Nginx security group ID** | Allow all |

Nginx must use the backends' **private IPs** for HTTP traffic. A browser connecting directly to a backend's public IP should not be able to reach its Apache port.

- Screenshot as `assignment_part1_security_module.png` — show both security groups and the group reference for backend port 80.
- After Task 4 deploys the resources, screenshot as `assignment_part1_security_groups_console.png` — show the deployed inbound rules for both groups.

### Step 1.5: Define Reusable Local Values (4 marks)

In `locals.tf`, use the current Codespace's public IPv4 address for SSH. Define a common naming convention using `env_prefix` and reuse the same common tags and backend list across your modules.

```hcl
data "http" "my_ip" {
  url = "https://icanhazip.com"
}

locals {
  my_ip = "${chomp(data.http.my_ip.response_body)}/32"

  common_tags = {
    Environment = var.env_prefix
    Project     = "Assignment-2"
    ManagedBy   = "Terraform"
  }

  backend_servers = var.backend_servers
}
```

Confirm that the response is an IPv4 address before applying. Apply from the same Codespace you use for SSH.

- Screenshot as `assignment_part1_locals_tf.png` — show dynamic SSH source IP detection, tags, and the backend list.

---

## Task 2: Create and Reuse the EC2 Webserver Module

**12 marks**

### Step 2.1: Implement the Webserver Module (8 marks)

In `modules/webserver/`, accept `env_prefix`, `instance_name`, `instance_type`, `ami_id`, `availability_zone`, `subnet_id`, `security_group_id`, `public_key`, `script_path`, `instance_suffix`, and `common_tags`.

1. Create one EC2 key pair per module instance, with a unique name based on the environment prefix and suffix. Read the public key with `file(pathexpand(var.public_key))`.
2. Create an EC2 instance in the supplied subnet and security group. Assign a public IP for SSH, use the supplied AMI, attach the key pair, and require IMDSv2 with `http_tokens = "required"`. Merge the common tags with a unique `Name` tag.
3. Render the User Data script with `templatefile` so each backend can display its own name and role. Use script paths relative to the root project:

   ```hcl
   user_data = templatefile("${path.root}/${var.script_path}", {
     server_name = var.instance_name
     server_role = var.instance_name == "web-3" ? "Backup" : "Primary"
   })
   ```

4. Expose `instance_id`, `public_ip`, and `private_ip` as outputs.

- Screenshot as `assignment_part2_webserver_module_variables.png` — show the module inputs.
- Screenshot as `assignment_part2_webserver_module_main.png` — show the EC2 resource, key pair, tags, and User Data.
- Screenshot as `assignment_part2_webserver_module_outputs.png` — show the three outputs.

### Step 2.2: Create One Proxy and Three Backends (4 marks)

In root `main.tf`, connect the networking and security modules to `aws_vpc.myapp_vpc`. Each EC2 module uses the public subnet ID from the networking module and the appropriate security group ID. Instantiate the webserver module once for Nginx and use `for_each`, keyed by backend name, for the three Apache instances.

```hcl
module "networking" {
  source                 = "./modules/networking"
  vpc_id                 = aws_vpc.myapp_vpc.id
  default_route_table_id = aws_vpc.myapp_vpc.default_route_table_id
  subnet_cidr_block      = var.subnet_cidr_block
  availability_zone      = var.availability_zone
  env_prefix             = var.env_prefix
}

module "security" {
  source     = "./modules/security"
  vpc_id     = aws_vpc.myapp_vpc.id
  env_prefix = var.env_prefix
  my_ip      = local.my_ip
}

module "nginx_server" {
  source            = "./modules/webserver"
  env_prefix        = var.env_prefix
  instance_name     = "nginx-proxy"
  instance_type     = var.instance_type
  ami_id            = var.ami_id
  availability_zone = var.availability_zone
  subnet_id         = module.networking.subnet_id
  security_group_id = module.security.nginx_sg_id
  public_key        = var.public_key
  script_path       = "scripts/nginx-setup.sh"
  instance_suffix   = "nginx"
  common_tags       = local.common_tags
}

module "backend_servers" {
  for_each = { for server in local.backend_servers : server.name => server }

  source            = "./modules/webserver"
  env_prefix        = var.env_prefix
  instance_name     = each.value.name
  instance_type     = var.instance_type
  ami_id            = var.ami_id
  availability_zone = var.availability_zone
  subnet_id         = module.networking.subnet_id
  security_group_id = module.security.backend_sg_id
  public_key        = var.public_key
  script_path       = each.value.script_path
  instance_suffix   = each.value.suffix
  common_tags       = local.common_tags
}
```

- Screenshot as `assignment_part2_main_tf_modules.png` — show both module calls and their security group IDs.

---

## Task 3: Prepare the Apache and Nginx User Data Scripts

**16 marks**

### Step 3.1: Set Up the Apache Backends (8 marks)

Create `scripts/apache-setup.sh`. The first two declarations are Terraform template values from Task 2. The script installs Apache, reads nonsecret instance metadata using IMDSv2, and writes a page that identifies the backend and its role.

```bash
#!/usr/bin/env bash
set -euo pipefail

server_name='${server_name}'
server_role='${server_role}'
imds=http://169.254.169.254

dnf upgrade -y
dnf install -y httpd
hostnamectl set-hostname "$server_name"

token=$(curl -fsS --retry 4 --max-time 5 -X PUT "$imds/latest/api/token" \
  -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
metadata() {
  curl -fsS --max-time 5 -H "X-aws-ec2-metadata-token: $token" \
    "$imds/latest/meta-data/$1"
}
private_ip=$(metadata local-ipv4)
public_ip=$(metadata public-ipv4)
public_dns=$(metadata public-hostname || printf 'Unavailable')
instance_id=$(metadata instance-id)

cat > /var/www/html/index.html <<EOF
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Assignment 02 Backend</title>
  <style>body {font-family: sans-serif; margin: 3rem; background: #eff6ff; color: #172554;}</style>
</head>
<body>
  <h1>Backend: $server_name</h1>
  <p>Role: $server_role</p>
  <p>Hostname: $(hostname)</p>
  <p>Instance ID: $instance_id</p>
  <p>Private IP: $private_ip</p>
  <p>Public IP: $public_ip</p>
  <p>Public DNS: $public_dns</p>
  <p>Deployed: $(date -u '+%Y-%m-%d %H:%M:%S UTC')</p>
  <p>Status: Active and running</p>
</body>
</html>
EOF

chmod 0644 /var/www/html/index.html
systemctl enable --now httpd
```

- Screenshot as `assignment_part3_apache_script.png` — show the server identity, IMDSv2 setup, and generated page.
- After Task 4, capture `assignment_part3_backend_webpage.png` using the local Apache check in Step 4.3.

### Step 3.2: Configure Nginx and HTTPS (8 marks)

Create `scripts/nginx-setup.sh`. The initial upstream addresses are valid loopback placeholders so Nginx can start and serve `/health` before the real backend addresses are known. The cached home page and the uncached `/backend-check` endpoint let you test caching and backend selection separately.

```bash
#!/usr/bin/env bash
set -euo pipefail

dnf upgrade -y
dnf install -y nginx openssl
install -d -m 0700 /etc/ssl/private
mkdir -p /etc/ssl/certs
install -d -o nginx -g nginx -m 0750 /var/cache/nginx

imds=http://169.254.169.254
token=$(curl -fsS --retry 4 --max-time 5 -X PUT "$imds/latest/api/token" \
  -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
public_ip=$(curl -fsS --max-time 5 -H "X-aws-ec2-metadata-token: $token" \
  "$imds/latest/meta-data/public-ipv4")

(
  umask 077
  openssl req -x509 -newkey rsa:2048 -sha256 -noenc -days 365 \
    -keyout /etc/ssl/private/selfsigned.key \
    -out /etc/ssl/certs/selfsigned.crt \
    -subj "/CN=$public_ip" \
    -addext "subjectAltName=IP:$public_ip" \
    -addext 'basicConstraints=CA:FALSE' \
    -addext 'keyUsage=digitalSignature,keyEncipherment' \
    -addext 'extendedKeyUsage=serverAuth'
)
chmod 0644 /etc/ssl/certs/selfsigned.crt

if [[ ! -e /etc/nginx/nginx.conf.bak ]]; then
  cp /etc/nginx/nginx.conf /etc/nginx/nginx.conf.bak
fi

cat > /etc/nginx/nginx.conf <<'NGINX'
user nginx;
worker_processes auto;
pid /run/nginx.pid;
error_log /var/log/nginx/error.log notice;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    log_format main '$remote_addr "$request" $status '
                    'Upstream: $upstream_addr Cache: $upstream_cache_status';
    access_log /var/log/nginx/access.log main;

    proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=my_cache:10m
                     max_size=1g inactive=60m use_temp_path=off;

    upstream backend_servers {
        zone backends 64k;
        # Replace these loopback placeholders in Task 5.
        server 127.0.0.1:8081 max_fails=1 fail_timeout=5s;
        server 127.0.0.1:8082 max_fails=1 fail_timeout=5s;
        server 127.0.0.1:8083 backup max_fails=1 fail_timeout=5s;
    }

    server {
        listen 443 ssl;
        server_name _;

        ssl_certificate /etc/ssl/certs/selfsigned.crt;
        ssl_certificate_key /etc/ssl/private/selfsigned.key;
        ssl_protocols TLSv1.2 TLSv1.3;

        add_header X-Frame-Options "SAMEORIGIN" always;
        add_header X-Content-Type-Options "nosniff" always;
        add_header Referrer-Policy "no-referrer" always;
        add_header X-Cache-Status $upstream_cache_status always;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_connect_timeout 2s;
        proxy_read_timeout 10s;
        proxy_next_upstream error timeout http_502 http_503 http_504;
        proxy_next_upstream_tries 3;

        location / {
            proxy_pass http://backend_servers;
            proxy_cache my_cache;
            proxy_cache_key "$scheme$host$request_uri";
            proxy_cache_valid 200 60m;
        }

        location = /backend-check {
            proxy_cache off;
            proxy_pass http://backend_servers/;
        }

        location = /health {
            default_type text/plain;
            return 200 "Nginx is healthy\n";
        }
    }

    server {
        listen 80;
        server_name _;

        location = /health {
            default_type text/plain;
            return 200 "Nginx is healthy\n";
        }

        location / {
            return 301 https://$host$request_uri;
        }
    }
}
NGINX

nginx -t
systemctl enable --now nginx
systemctl reload nginx
```

Make the scripts executable and check the Bash syntax before deploying:

```bash
chmod +x scripts/apache-setup.sh scripts/nginx-setup.sh
bash -n scripts/apache-setup.sh
bash -n scripts/nginx-setup.sh
```

- Screenshot as `assignment_part3_nginx_script.png` — show certificate generation, the upstream, and the proxy/cache settings.
- After Task 4, capture `assignment_part3_nginx_default_page.png` using the Nginx health check in Step 4.3.

---

## Task 4: Deploy and Verify the AWS Infrastructure

**12 marks**

### Step 4.1: Prepare the SSH Key and Deploy (4 marks)

From the Codespace, use your existing lab SSH key. Generate a pair only if it does not already exist:

```bash
mkdir -p ~/.ssh
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

- Screenshot as `assignment_part4_ssh_keygen.png` — show key generation or the existing public key file name. Keep the private key contents out of the screenshot.

After implementing the outputs in Step 4.2, initialize and format Terraform, then validate and review the plan in `project/`. Verify that the provider is set to Singapore. Check that the plan shows the root VPC, the networking module’s subnet, Internet Gateway, and default route table, one Nginx instance, and three Apache instances.

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=assignment02.tfplan
```

- Screenshot as `assignment_part4_terraform_init.png` — show successful provider initialization.
- Screenshot as `assignment_part4_terraform_validate.png` — show that the configuration validates.
- Screenshot as `assignment_part4_terraform_plan.png` — show the planned EC2 resources and plan summary.

Apply the reviewed plan:

```bash
terraform apply assignment02.tfplan
```

- Screenshot as `assignment_part4_terraform_apply.png` — show successful creation of the stack.

### Step 4.2: Give the Stack Useful Outputs (4 marks)

Add these outputs before planning. Include the proxy endpoint and the private IP of each backend in your configuration guide.

```hcl
output "vpc_id" {
  description = "Assignment VPC ID"
  value       = aws_vpc.myapp_vpc.id
}

output "subnet_id" {
  description = "Assignment subnet ID"
  value       = module.networking.subnet_id
}

output "igw_id" {
  description = "Internet Gateway attached to the assignment VPC"
  value       = module.networking.igw_id
}

output "route_table_id" {
  description = "VPC main route table used by the public subnet"
  value       = module.networking.route_table_id
}

output "nginx_public_ip" {
  description = "Nginx proxy public IPv4 address"
  value       = module.nginx_server.public_ip
}

output "nginx_instance_id" {
  description = "Nginx instance ID"
  value       = module.nginx_server.instance_id
}

output "backend_servers_info" {
  description = "Backend addresses by name"
  value = {
    for name, server in module.backend_servers : name => {
      instance_id = server.instance_id
      private_ip  = server.private_ip
      public_ip   = server.public_ip
    }
  }
}

output "configuration_guide" {
  description = "Endpoints to configure and verify in Task 5"
  value = <<-EOT
    Nginx: https://${module.nginx_server.public_ip}/
    Use these private IPs in the upstream block:
    web-1: ${module.backend_servers["web-1"].private_ip}
    web-2: ${module.backend_servers["web-2"].private_ip}
    web-3 (backup): ${module.backend_servers["web-3"].private_ip}
  EOT
}
```

After apply, run:

```bash
terraform output
terraform output -json > outputs.json
cat outputs.json
```

- Screenshot as `assignment_part4_terraform_output.png` — show the VPC, subnet, Internet Gateway, and route table IDs, plus the proxy and backend outputs.
- Screenshot as `assignment_part4_outputs_json.png` — show the generated JSON outputs.

### Step 4.3: Verify the AWS Console and Bootstrap (4 marks)

In the **Singapore** console, find the VPC using the `vpc_id` output. Check the subnet’s **Route table** tab: the table ID should match the `route_table_id` output, be the VPC’s main route table, and contain `0.0.0.0/0` with the Internet Gateway from the `igw_id` output as its target. Verify both security groups, the key pairs, and all four running EC2 instances. Wait for User Data to finish before testing.

- Screenshot as `assignment_part4_aws_vpc.png` — show the VPC and region.
- Screenshot as `assignment_part4_aws_subnet.png` — show the public subnet, its route table ID, and the default route to the Internet Gateway.
- Screenshot as `assignment_part4_aws_security_groups.png` — show the Nginx and backend security groups.
- Screenshot as `assignment_part4_aws_instances.png` — show all four assignment instances.

For first SSH connections, [check each instance's SSH host key fingerprint in its EC2 system log](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/connection-prereqs-general.html) and record the key only after the fingerprint matches. With a verified SSH connection to a backend, check its local Apache page:

```bash
curl -fsS http://127.0.0.1/
```

Use the output for the Task 3 backend page screenshot. From your Codespace, set the proxy IP and check its initial Nginx response:

```bash
assignment02_nginx_ip=$(terraform output -raw nginx_public_ip)
curl -fsS "http://$assignment02_nginx_ip/health"
```

Use the health response for the Task 3 Nginx screenshot. If either command fails after startup, review `/var/log/cloud-init-output.log` on that instance.

---

## Task 5: Configure and Test Nginx

**21 marks**

### Step 5.1: Configure the Actual Backend Addresses (4 marks)

From the Codespace, connect to Nginx using its verified host key:

```bash
assignment02_nginx_ip=$(terraform output -raw nginx_public_ip)
ssh -i ~/.ssh/id_ed25519 ec2-user@"$assignment02_nginx_ip"
```

- Screenshot as `assignment_part5_ssh_nginx.png` — show the Nginx host prompt.

Edit `/etc/nginx/nginx.conf`. In the `upstream` block, replace all three loopback addresses and ports with the backends' **private IPv4 addresses on port 80**, using `terraform output` from the Codespace. Keep the `backup` flag only on web-3.

```nginx
upstream backend_servers {
    zone backends 64k;
    server <web-1-private-ip>:80 max_fails=1 fail_timeout=5s;
    server <web-2-private-ip>:80 max_fails=1 fail_timeout=5s;
    server <web-3-private-ip>:80 backup max_fails=1 fail_timeout=5s;
}
```

- Screenshot as `assignment_part5_nginx_conf_updated.png` — show the three private addresses and web-3's backup role.

On Nginx, test the configuration. Restart only after the test passes:

```bash
sudo nginx -t
sudo systemctl restart nginx
sudo systemctl status nginx --no-pager
```

- Screenshot as `assignment_part5_nginx_test.png` — show the successful configuration test.
- Screenshot as `assignment_part5_nginx_restart.png` — show the active service after restart.

### Step 5.2: Verify HTTPS and Load Balancing (4 marks)

Return to your Codespace. Copy the lab server's **public certificate** over the verified SSH connection. Use it to check the HTTPS endpoint:

```bash
assignment02_cert="$HOME/.ssh/assignment02-nginx.crt"
scp -i ~/.ssh/id_ed25519 \
  "ec2-user@$assignment02_nginx_ip:/etc/ssl/certs/selfsigned.crt" \
  "$assignment02_cert"

curl --cacert "$assignment02_cert" -fsS "https://$assignment02_nginx_ip/health"
```

- Screenshot as `assignment_part5_ssl_warning.png` — show the successful HTTPS check with the lab certificate. This filename is retained from the original assignment.

Run ten requests against the uncached backend check. Identify responses from both primary servers and verify that web-3 does not respond while a primary is available.

```bash
for a02_request in $(seq 1 10); do
  curl --cacert "$assignment02_cert" -fsS \
    "https://$assignment02_nginx_ip/backend-check" | grep 'Backend:'
done
```

- Screenshot as `assignment_part5_web1_response.png` — show a web-1 response.
- Screenshot as `assignment_part5_web2_response.png` — show a web-2 response.
- Screenshot as `assignment_part5_load_balancing_demo.png` — show the sequence of requests and both primary backends.

### Step 5.3: Verify the Nginx Cache (4 marks)

Run two GET requests to the **same new URL** on the cached home page. The unique query value creates a new cache key. Inspect `X-Cache-Status`; expect `MISS` first and `HIT` next.

```bash
assignment02_cache_url="https://$assignment02_nginx_ip/?cache-test=$(date +%s)"
curl --cacert "$assignment02_cert" -fsS -D - -o /dev/null "$assignment02_cache_url"
curl --cacert "$assignment02_cert" -fsS -D - -o /dev/null "$assignment02_cache_url"
```

- Screenshot as `assignment_part5_cache_miss.png` — show the first response header.
- Screenshot as `assignment_part5_cache_hit.png` — show the second response header.

On the Nginx instance, check the cache directory and recent access logs:

```bash
sudo ls -la /var/cache/nginx/
sudo grep 'Cache:' /var/log/nginx/access.log | tail -20
```

- Screenshot as `assignment_part5_cache_directory.png` — show the Nginx cache directory after requests.
- Screenshot as `assignment_part5_access_log_cache.png` — show the cache statuses in the access log.

### Step 5.4: Verify Backend Failover (5 marks)

Use the backends' public IPs from `terraform output` for SSH. Verify each host key before connecting. Stop Apache first on web-1, run a fresh uncached request, then stop Apache on web-2 and retry. Always execute the service commands on the named **Apache backend**.

```bash
sudo systemctl stop httpd
systemctl is-active httpd
```

From the Codespace, repeat:

```bash
curl --cacert "$assignment02_cert" -fsS \
  "https://$assignment02_nginx_ip/backend-check" | grep 'Backend:'
```

With web-1 stopped, web-2 should respond. With both primaries stopped, web-3 should respond. Review `/var/log/nginx/error.log` on Nginx for the failed upstream connection attempts.

- Screenshot as `assignment_part5_web1_stopped.png` — show Apache inactive on web-1.
- Screenshot as `assignment_part5_web2_stopped.png` — show Apache inactive on web-2.
- Screenshot as `assignment_part5_backup_activated.png` — show web-3 responding with both primaries stopped.
- Screenshot as `assignment_part5_nginx_error_log.png` — show the pertinent upstream failures.

Start Apache again on **both** primaries, allow at least the upstream's configured `fail_timeout`, then repeat the uncached load-balancing test.

```bash
sudo systemctl start httpd
systemctl is-active httpd
```

- Screenshot as `assignment_part5_services_restored.png` — show traffic returning to web-1 and web-2.

### Step 5.5: Check TLS, Headers, Redirects, and Logs (4 marks)

In the Codespace, verify the certificate's IP SAN, inspect the HTTPS security headers, and measure a response time. Check that an HTTP request for `/` redirects to HTTPS.

```bash
openssl x509 -in "$assignment02_cert" -noout -subject -dates -ext subjectAltName
curl --cacert "$assignment02_cert" -fsS -D - -o /dev/null \
  -w 'Total time: %{time_total} seconds\n' "https://$assignment02_nginx_ip/backend-check"
curl -sS -D - -o /dev/null "http://$assignment02_nginx_ip/"
```

- Screenshot as `assignment_part5_ssl_certificate.png` — show the certificate subject and public IP SAN.
- Screenshot as `assignment_part5_security_headers.png` — show the security headers and timing.
- Screenshot as `assignment_part5_http_redirect.png` — show the redirect status and HTTPS `Location`.

On the Nginx instance, compare access and error logs. Explain observed cache requests, upstream addresses, and failures in your PDF.

```bash
sudo tail -50 /var/log/nginx/error.log
sudo tail -50 /var/log/nginx/access.log
```

- Screenshot as `assignment_part5_error_log_analysis.png` — show the relevant error-log entries.
- Screenshot as `assignment_part5_access_log_analysis.png` — show the relevant access-log entries.

---

## Task 6: Configure Error Pages, Rate Limits, and Health Monitoring

**10 marks**

Complete all three steps before destroying the AWS stack in Task 7.

### Step 6.1: Custom Error Pages (3 marks)

Create custom 404, 502, and 503 pages. Configure Nginx to serve them and use `proxy_intercept_errors on;` for proxied error responses. Use a fresh missing URL for the 404 test and the uncached endpoint with backends stopped for the 502 test. Restore the services afterwards.

- Screenshot as `task6_custom_404.png` — show your custom 404 page.
- Screenshot as `task6_custom_502.png` — show your custom 502 page.

### Step 6.2: Request Rate Limiting (3 marks)

Define `limit_req_zone` in the `http` block and apply `limit_req` in the proxied location. Set `limit_req_status 429;` so the rejection status matches the assignment. On your own lab endpoint, send a small controlled burst above the configured threshold.

- Screenshot as `task6_rate_limit_config.png` — show the zone, location directive, and status.
- Screenshot as `task6_rate_limit_test.png` — show the HTTP 429 result.

### Step 6.3: Backend Health Monitoring (4 marks)

Create a script that checks backend HTTP health every 30 seconds, logs status, and alerts on failure. Use the backends' private IPs from the Nginx instance to check HTTP. If you automate recovery, restart Apache on the correct lab backend using authorized access and record the action.

- Submit the health-check script in `project/scripts/`.
- Screenshot as `task6_health_check_script.png` — show the script.
- Screenshot as `task6_health_log.png` — show a health check and a recorded failure or recovery.

---

## Task 7: Document the Project and Remove the AWS Resources

**8 marks**

### Step 7.1: Document the Implementation (4 marks)

Write `project/README.md` with an architecture diagram, prerequisites, deployment instructions, module inputs and outputs, security-group rules, backend configuration, tests, log locations, and troubleshooting. Document the VPC in root `main.tf`, how its ID and default route table ID are passed to the networking module, and how the subnet routes internet traffic through the Internet Gateway. Explain what the backup test proves and the limitation of having one proxy in one Availability Zone.

- Screenshot as `assignment_part6_readme.png` — show the project README and architecture overview.

### Step 7.2: Destroy and Verify (4 marks)

After completing the tests in Tasks 5 and 6, review the destroy prompt in your assigned AWS account. Confirm only when the listed resources belong to your assignment.

```bash
terraform destroy
```

- Screenshot as `assignment_part6_terraform_destroy_prompt.png` — show the destroy summary before confirming.
- Screenshot as `assignment_part6_terraform_destroy_complete.png` — show completion.

Check that the Terraform state lists no managed resource addresses. In Singapore, verify that no instances belonging to this stack are still active. Replace `YOUR_ENV_PREFIX` below with the value you used in `terraform.tfvars`.

```bash
terraform state list
assignment02_env_prefix='YOUR_ENV_PREFIX'
aws ec2 describe-instances --region ap-southeast-1 \
  --filters 'Name=tag:Project,Values=Assignment-2' \
            "Name=tag:Environment,Values=$assignment02_env_prefix" \
            'Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down' \
  --query 'Reservations[].Instances[].InstanceId' --output json
```

The EC2 query should return `[]`. In the console, also verify that the assignment VPC, its public subnet, its main route table, and its Internet Gateway have been removed. Recently terminated instances may still appear in the console.

- Screenshot as `assignment_part6_aws_instances_destroyed.png` — show the completed cleanup for your instances in Singapore.
- Screenshot as `assignment_part6_empty_state.png` — show `terraform state list` with no managed resources.

---

## Grading Rubric

All seven tasks are required and together are worth **100 marks**. In Task 6, custom error pages are worth 3 marks, rate limiting is worth 3, and backend health monitoring is worth 4. Code and report quality are assessed within the relevant task.

| Required work | Marks | Evidence and criteria |
| --- | ---: | --- |
| Task 1: Project and infrastructure | 21 | Project files, variables, root VPC, subnet, gateway, default route table, security groups, and locals |
| Task 2: Webserver module | 12 | Reusable inputs and outputs, unique instances, and correct group assignment |
| Task 3: User Data scripts | 16 | Working Apache and Nginx bootstrap, backend identity, and TLS/cache configuration |
| Task 4: AWS deployment | 12 | Reviewed plan, successful apply, outputs, and console verification of the VPC and main route |
| Task 5: Nginx tests | 21 | Private upstreams, load balancing, cache, failover, TLS, and log analysis |
| Task 6: Error pages, rate limiting, and health monitoring | 10 | Custom error responses, verified HTTP 429, and a health-check script and logs |
| Task 7: Documentation and cleanup | 8 | Project README, complete PDF evidence, and verified removal |
| **Total** | **100** | |

## Troubleshooting

- **Terraform cannot find the AMI:** Check the region and architecture. Select a current Singapore Amazon Linux 2023 x86-64 AMI if the example image is unavailable.
- **Nginx returns 502:** Run `sudo nginx -t`, check that the upstream uses backend private IPs, verify that the backend security group permits port 80 from the Nginx group, and confirm `httpd` is active.
- **HTTPS verification fails:** Check that the endpoint IP matches the certificate's SAN and that your copied certificate came from the current instance over verified SSH. Instance replacement may require copying the new certificate.
- **The cache does not show HIT:** Repeat the same new URL on `/`, keep the host and query string identical, and inspect the access log for the upstream response and cache status.
- **Destroy fails or state is locked:** Check that no other Terraform operation is running. Resolve the error using the existing state, then retry and check AWS for remaining resources.

## Summary

Terraform creates the VPC in root `main.tf`, and the networking module configures its public subnet, Internet Gateway, and default route table. EC2 User Data sets up Nginx and Apache. Your evidence shows that the two primaries receive live traffic, the cache serves repeated requests, and the backup responds after both primaries stop. The additional checks verify custom errors, rate limiting, and health monitoring. The final checks confirm cleanup.

## Final Submission Checklist

- [ ] The VPC is defined in root `main.tf`, and the public subnet uses the VPC’s main route table with an Internet Gateway route.
- [ ] All four instances deployed in `ap-southeast-1`, with backend HTTP restricted to the Nginx security group.
- [ ] I demonstrated both primaries, a cache MISS and HIT, backup activation, restored services, and verified HTTPS.
- [ ] I destroyed the lab stack and captured the state and AWS console checks.
- [ ] I tested the custom error pages, rate limiting, and backend health monitor before cleanup.
- [ ] I used all 61 required screenshot filenames and included captions in the PDF.
- [ ] My submission includes the project code and example variables. My evidence and Git history contain no credentials, private keys, or Terraform state.
- [ ] My instructor can open the assignment folder on GitHub and the submitted PDF.

## Submission

Save the report as `Assignments/Assignment02/Assignment02_Solution.pdf`. Include your full name, registration number, course and section, GitHub username, and the link to your assignment folder. Organize the report in task order with an architecture diagram, short deployment notes, test results, screenshot captions, troubleshooting, and cleanup evidence. Cite external resources used in your work.

Commit and push `Assignments/Assignment02/` in your existing `CC` repository. Include this handout, the implementation under `project/`, `terraform.tfvars.example`, the PDF, and the screenshots. If your repository ignores PDFs, stage just the report from the root of `CC`:

```bash
git add -f Assignments/Assignment02/Assignment02_Solution.pdf
```

Submit the GitHub folder URL and the PDF using the course submission instructions. This is an individual assignment; explain your own implementation and include your own evidence.

## Official References

- [AWS: Regions and Availability Zones](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html)
- [AWS: Security group rules and references](https://docs.aws.amazon.com/vpc/latest/userguide/security-group-rules.html)
- [AWS: Subnet route tables](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-route-tables.html)
- [AWS: Use IMDSv2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html)
- [AWS: Verify an EC2 SSH host fingerprint](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/connection-prereqs-general.html)
- [HashiCorp: Terraform modules](https://developer.hashicorp.com/terraform/language/modules)
- [HashiCorp: Terraform templatefile function](https://developer.hashicorp.com/terraform/language/functions/templatefile)
- [HashiCorp: Inspect Terraform state](https://developer.hashicorp.com/terraform/cli/commands/state/list)
- [Nginx: Upstream servers and the backup option](https://nginx.org/en/docs/http/ngx_http_upstream_module.html#server)
- [Nginx: Reverse proxy and cache configuration](https://nginx.org/en/docs/http/ngx_http_proxy_module.html)
- [Nginx: Rate limiting and status codes](https://nginx.org/en/docs/http/ngx_http_limit_req_module.html)
- [curl: Verify a TLS certificate](https://curl.se/docs/sslcerts.html)
