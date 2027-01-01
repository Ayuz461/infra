#!/usr/bin/env bash
# Checks deploy.sh with tiny fake apps and a registry on this machine.
# Needs Docker. Don't run it on the real server: it replaces the onceonly app.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -f apps/onceonly/current-tag ]]; then
  echo "onceonly is already deployed here. Stopping." >&2
  exit 1
fi

export REGISTRY=localhost:5000
export WAIT_SECONDS=5
v1=$(printf '1%.0s' {1..40})     # healthy
v2=$(printf '2%.0s' {1..40})     # healthy
crash=$(printf '3%.0s' {1..40})  # stops as soon as it starts
wrong=$(printf '4%.0s' {1..40})  # runs, but reports another commit ID
missing=$(printf '5%.0s' {1..40}) # was never built

cleanup() {
  TAG=$v1 docker compose -f apps/onceonly/compose.yml down &> /dev/null || true
  docker rm -f test-registry &> /dev/null || true
  docker network rm apps &> /dev/null || true
  rm -f apps/onceonly/current-tag
}
trap cleanup EXIT

build() { # build <tag> <commit to report> <command>
  docker build -q -t "$REGISTRY/onceonly:$1" - > /dev/null <<DOCKERFILE
FROM busybox
STOPSIGNAL SIGKILL
RUN mkdir /www && echo '{"status":"ok","commit":"$2"}' > /www/health
CMD $3
DOCKERFILE
  docker push -q "$REGISTRY/onceonly:$1" > /dev/null
}

expect_live() { # expect_live <commit ID>
  answer=$(curl -fs http://127.0.0.1:8001/health || true)
  if [[ $answer != *"$1"* ]]; then
    echo "FAIL: expected $1 to be live" >&2
    exit 1
  fi
}

expect_deploy_fails() { # expect_deploy_fails <app> <tag>
  if scripts/deploy.sh "$1" "$2" &> /tmp/deploy.log; then
    echo "FAIL: deploying $1 $2 should have failed" >&2
    exit 1
  fi
}

docker network create apps > /dev/null
docker run -d --name test-registry -p 127.0.0.1:5000:5000 registry:3 > /dev/null
curl -fs --retry 20 --retry-delay 1 --retry-all-errors http://localhost:5000/v2/ > /dev/null

serve="httpd -f -p 8000 -h /www"
build "$v1" "$v1" "$serve"
build "$v2" "$v2" "$serve"
build "$crash" "$crash" "false"
build "$wrong" "$v1" "$serve"

scripts/deploy.sh onceonly "$v1" > /dev/null 2>&1
expect_live "$v1"
echo "ok: first deploy"

scripts/deploy.sh onceonly "$v2" > /dev/null 2>&1
expect_live "$v2"
echo "ok: second deploy replaces the first"

expect_deploy_fails onceonly "$crash"
expect_live "$v2"
echo "ok: a version that crashes is rolled back"

expect_deploy_fails onceonly "$wrong"
expect_live "$v2"
echo "ok: a version that reports the wrong commit is rolled back"

expect_deploy_fails onceonly "$missing"
expect_live "$v2"
echo "ok: a version that does not exist changes nothing"

expect_deploy_fails "../../etc" "$v1"
expect_deploy_fails onceonly "latest; id"
echo "ok: bad input is refused"

[[ $(cat apps/onceonly/current-tag) == "$v2" ]]

# Hold the lock, as another deploy would, and check that a new deploy waits for it.
exec 8> apps/deploy.lock
flock 8
scripts/deploy.sh onceonly "$v1" &> /dev/null 8>&- &
sleep 3
expect_live "$v2"
flock -u 8
wait $!
expect_live "$v1"
echo "ok: a deploy waits for the one before it"

echo "All deploy tests passed."
