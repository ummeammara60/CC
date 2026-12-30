#!/usr/bin/env bash
# Run on the Nginx instance with sudo (Task 6: error pages + rate limit)
set -euo pipefail
conf=/etc/nginx/nginx.conf
if grep -q a02_limit "$conf"; then echo "Already applied"; exit 0; fi
cp "$conf" "$conf.task5"

mkdir -p /usr/share/nginx/errors
page() {
  cat > /usr/share/nginx/errors/$1.html <<EOF
<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$1 - $2</title>
<style>
body {margin:0; min-height:100vh; display:grid; place-items:center; font-family:system-ui,sans-serif; text-align:center; background:linear-gradient(135deg,$3,$4);}
main {background:#fff; color:#27213c; padding:2.5rem 4rem; border-radius:28px; box-shadow:0 20px 50px rgba(0,0,0,.25);}
h1 {font-size:6rem; margin:0; color:$4;}
</style></head>
<body><main><h1>$1</h1><h2>$2</h2><p>$5</p><small>Assignment 02 - Nginx proxy</small></main></body></html>
EOF
}
page 404 "Page not found" '#a18cd1' '#d6438a' "The page you asked for does not exist."
page 502 "Bad gateway" '#43cea2' '#185a9d' "No backend server could answer right now."
page 503 "Service unavailable" '#f6d365' '#e8590c' "Please try again in a moment."

cat > /etc/nginx/a02-errors.conf <<'CONF'
proxy_intercept_errors on;
error_page 404 /404.html;
error_page 502 /502.html;
error_page 503 /503.html;
location ~ ^/(404|502|503)\.html$ {
    root /usr/share/nginx/errors;
    internal;
}
CONF

sed -i '/upstream backend_servers {/i\    limit_req_zone $binary_remote_addr zone=a02_limit:10m rate=5r/s;\n    limit_req_status 429;' "$conf"
sed -i '/proxy_pass http:\/\/backend_servers/a\            limit_req zone=a02_limit burst=5 nodelay;' "$conf"
sed -i '/ssl_protocols/a\        include /etc/nginx/a02-errors.conf;' "$conf"

nginx -t
systemctl reload nginx
echo "Task 6 applied"
