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

# one colour theme per server
case "$server_name" in
  web-1) c1='#ff7eb3'; c2='#7a5cff' ;;
  web-2) c1='#00c6a7'; c2='#1e6fff' ;;
  *)     c1='#ffb347'; c2='#ff5e62' ;;
esac

cat > /var/www/html/index.html <<EOF
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Assignment 02 Backend</title>
  <style>
    body {margin:0; min-height:100vh; display:grid; place-items:center; font-family:system-ui,sans-serif; background:linear-gradient(135deg,$c1,$c2);}
    main {background:#fff; color:#27213c; padding:2rem 3rem; border-radius:24px; box-shadow:0 20px 50px rgba(0,0,0,.25);}
    h1 {margin-top:0; color:$c2;}
    p {margin:.4rem 0; padding:.4rem .8rem; background:#f5f3ff; border-radius:10px;}
  </style>
</head>
<body>
<main>
  <h1>Backend: $server_name</h1>
  <p>Role: $server_role</p>
  <p>Hostname: $(hostname)</p>
  <p>Instance ID: $instance_id</p>
  <p>Private IP: $private_ip</p>
  <p>Public IP: $public_ip</p>
  <p>Public DNS: $public_dns</p>
  <p>Deployed: $(date -u '+%Y-%m-%d %H:%M:%S UTC')</p>
  <p>Status: Active and running</p>
</main>
</body>
</html>
EOF

chmod 0644 /var/www/html/index.html
systemctl enable --now httpd
