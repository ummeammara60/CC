#!/usr/bin/env bash
# Usage: backend-health-check.sh <web1_ip> <web2_ip> <web3_ip>
log=/var/log/backend-health.log
[[ $# -eq 3 ]] || { echo "Need 3 backend private IPs"; exit 1; }
ips=("$@")
names=(web-1 web-2 web-3)
last=(UP UP UP)

while true; do
  for i in 0 1 2; do
    if curl -fsS --max-time 5 -o /dev/null "http://${ips[$i]}/"; then
      state=UP
    else
      state=DOWN
    fi
    msg="$(date '+%F %T') ${names[$i]} ${ips[$i]} $state"
    if [[ $state == DOWN ]]; then
      msg="$msg ALERT: health check failed"
      logger -p user.err "$msg"
    elif [[ ${last[$i]} == DOWN ]]; then
      msg="$msg RECOVERED"
    fi
    echo "$msg" >> "$log"
    last[$i]=$state
  done
  sleep 30
done
