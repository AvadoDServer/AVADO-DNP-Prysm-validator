#!/bin/bash
# test/token.sh IMAGE: the page and the monitor get the token the validator
# client asks for. Without it the page and the Admin show no validator keys.
# Needs Docker. The containers have no network, so no key is ever used.
IMAGE=$1 C=validator-token-test FAILED=0
trap 'docker rm -f $C >/dev/null 2>&1; docker volume rm -f $C >/dev/null 2>&1' EXIT

run() { docker rm -f $C >/dev/null 2>&1; docker run -d --name $C --network none -e EXTRA_OPTS= -v $C:/root "$IMAGE" >/dev/null; }
# HTTP codes of the key list, asked as the page does (with what /auth-token.txt
# says) and with a wrong token
ask() {
  docker exec $C sh -c 'for T in "$(curl -s -m 3 http://localhost:81/auth-token.txt)" wrong; do
    curl -s -o /dev/null -m 3 -w "%{http_code} " -H "Authorization: Bearer $T" http://localhost:7500/eth/v1/keystores; done'
}
# Without a beacon node the client has no keys to list yet and says 500, but only
# to somebody with the right token. Without it: 400, 401 or 403.
check() {
  for i in $(seq 1 30); do R=$(ask); case "$R" in [25]00\ 40[013]\ ) echo "PASS  $1"; return;; esac; sleep 1; done
  echo "FAIL  $1: the page's token gets HTTP ${R% * }, a wrong one ${R#* }, the page's has $(docker exec $C sh -c 'wc -c </usr/share/nginx/wizard/auth-token.txt') characters"; FAILED=1
}

docker volume rm -f $C >/dev/null 2>&1
run; check "new install"
docker restart -t 30 $C >/dev/null; check "restart"
docker exec $C supervisorctl restart validator >/dev/null; sleep 2; check "validator client restarted from the page"
docker exec $C sh -c 'mkdir -p /root/.eth2validators/prysm-wallet-v2; echo old >/root/.eth2validators/auth-token; echo old >/root/.eth2validators/prysm-wallet-v2/auth-token'
run; check "update, with tokens left by older versions in both places"
exit $FAILED
