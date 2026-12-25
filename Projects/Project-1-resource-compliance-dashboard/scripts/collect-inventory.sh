#!/usr/bin/env bash
# Exit 0 = all PASS, 1 = violations, 2 = collection failed (old snapshot kept)
set -Eeuo pipefail
trap 'exit 2' ERR
export PATH="$PATH:/snap/bin"
export AWS_DEFAULT_REGION=ap-south-1
OUT=/var/www/cc/status.json
TMP=$(mktemp /var/www/cc/.status.XXXXXX)
trap 'rm -f "$TMP"' EXIT

instances=$(aws ec2 describe-instances \
  --filters Name=tag:Project,Values=cc-project1 Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].{id:InstanceId,ip:PrivateIpAddress,state:State.Name,tags:Tags,sgs:SecurityGroups[].GroupId}' --output json)

check_health() {
  local url="http://$1/health"
  [[ $2 == dashboard ]] && url=https://127.0.0.1/health
  if curl -skf --max-time 4 "$url" >/dev/null; then echo healthy; else echo unhealthy; fi
}

rows=()
while read -r item; do
  ip=$(jq -r .ip <<<"$item")
  role=$(jq -r '.tags[] | select(.Key=="Role") | .Value' <<<"$item")
  mapfile -t sgs < <(jq -r '.sgs[]' <<<"$item")
  open=$(aws ec2 describe-security-groups --group-ids "${sgs[@]}" \
    --query 'SecurityGroups[].IpPermissions[?contains(IpRanges[].CidrIp, `0.0.0.0/0`)][].to_string(FromPort)' --output json)
  health=$(check_health "$ip" "$role")
  rows+=("$(jq -c --argjson open "$open" --arg health "$health" '
    (.tags | map({(.Key): .Value}) | add) as $t
    | (["Project","Environment","Owner","ManagedBy"] - ($t | keys)) as $miss
    | {name: $t.Name, id, private_ip: .ip, state,
       tags: ($t | {Project, Environment, Owner, ManagedBy}),
       missing_tags: $miss, public_ports: ($open | map(if . == "null" then "all" else . end)), health: $health}
    | .status = (if ($miss|length)==0 and .state=="running" and (.public_ports|length)==0 and $health=="healthy" then "PASS" else "FAIL" end)
  ' <<<"$item")")
done < <(jq -c '.[]' <<<"$instances")

(( ${#rows[@]} > 0 )) || exit 2
printf '%s\n' "${rows[@]}" | jq -s --arg at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '{collected_at:$at, instances:sort_by(.name)}' >"$TMP"
chmod 644 "$TMP"
mv "$TMP" "$OUT"
cp "$OUT" /opt/cc/reports/last-scan.json
trap - ERR
/opt/cc/check-compliance.sh "$OUT"
