#!/usr/bin/env bash
# inventory-sweep.sh — Move 1 of the RSA Readiness Plan, as a script.
# Finds RSA touchpoints across certs, SSH, source, and DNS/DKIM.
# Usage: ./inventory-sweep.sh domain1 domain2 ... -- code_dir1 code_dir2 ...
# Everything after -- is treated as a source tree to grep.
# Note: run the certificate checks from a host with direct internet egress;
# behind an HTTP proxy, openssl s_client cannot use it — run on the server.
set -u
DOMAINS=(); DIRS=(); SEEN_SEP=0
for a in "$@"; do
  if [ "$a" = "--" ]; then SEEN_SEP=1; continue; fi
  if [ $SEEN_SEP -eq 0 ]; then DOMAINS+=("$a"); else DIRS+=("$a"); fi
done

echo "=== Certificates (what your servers actually present) ==="
for d in "${DOMAINS[@]}"; do
  echo "-- $d"
  echo | openssl s_client -connect "$d:443" -servername "$d" 2>/dev/null \
    | openssl x509 -noout -text 2>/dev/null \
    | grep -E 'Signature Algorithm|Public-Key' | sort -u
done

echo; echo "=== SSH: your keys ==="
for k in ~/.ssh/*.pub; do [ -f "$k" ] && ssh-keygen -l -f "$k"; done

echo; echo "=== SSH: host keys this machine offers (if it is a server) ==="
ls /etc/ssh/ssh_host_*_key.pub 2>/dev/null
sshd -T 2>/dev/null | grep -i '^hostkey ' || true

echo; echo "=== DKIM: direct and delegated selectors ==="
for d in "${DOMAINS[@]}"; do
  for sel in default mail google s1 s2 brevo brevo1 brevo2; do
    ans=$(curl -s "https://dns.google/resolve?name=${sel}._domainkey.${d}&type=TXT" \
      | grep -o 'v=DKIM1[^"]*' | head -1)
    [ -n "$ans" ] && echo "$d selector=$sel: ${ans:0:60}..."
    cname=$(curl -s "https://dns.google/resolve?name=${sel}._domainkey.${d}&type=CNAME" \
      | grep -o '"data":"[^"]*"' | head -1)
    [ -n "$cname" ] && echo "$d selector=$sel is a CNAME -> resolve the target for the key"
  done
done

echo; echo "=== Source trees: RSA identifiers ==="
for dir in "${DIRS[@]}"; do
  echo "-- $dir"
  grep -rnE "RS256|PS256|ssh-rsa|rsa-sha2|BEGIN RSA|RSA_PKCS1|createSign\('RSA" \
    "$dir" --exclude-dir=node_modules --exclude-dir=.git 2>/dev/null | head -20
done
echo; echo "Sweep complete. Every hit becomes a row in your register."
