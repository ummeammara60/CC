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
