#!/usr/bin/env bash
# Starts a DISPOSABLE Docker of its own inside a container, with a registry
# and test images, for docker_e2e_test.dart. The Docker of this computer only
# holds that one container; nothing else on it is read or changed.
#
#   disposable_docker.sh <name> [docker version, e.g. 28 or 29]
#
# Remove it with: docker rm -f -v <name>
set -euo pipefail
name=${1:?name}
version=${2:-28}
case "$name" in gn-docker-*) ;; *) echo 'the name must start with gn-docker-' >&2; exit 1 ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for i in "docker:$version-dind" curlimages/curl:8.11.1 registry:2 busybox:1.37; do
  docker image inspect "$i" >/dev/null 2>&1 || docker pull -q "$i"
done
# curl is what the app asks registries with; the image has none.
docker build -q --network none -t "gn-docker:$version" - <<D >/dev/null
FROM curlimages/curl:8.11.1 AS curl
FROM docker:$version-dind
COPY --from=curl /usr/bin/curl /usr/bin/curl
COPY --from=curl /usr/lib/ /opt/curl/
COPY --from=curl /lib/ /opt/curl/
RUN mv /usr/bin/curl /usr/bin/curl.bin && printf '#!/bin/sh\nLD_LIBRARY_PATH=/opt/curl exec /usr/bin/curl.bin "\$@"\n' >/usr/bin/curl && chmod 755 /usr/bin/curl
D
# /run is empty after a power failure, as on a real system.
docker run -d --privileged --tmpfs /run --name "$name" -e DOCKER_TLS_CERTDIR= --hostname "$name" "gn-docker:$version" \
  dockerd --host=unix:///var/run/docker.sock >/dev/null
for _ in $(seq 60); do docker exec -e DOCKER_HOST=unix:///var/run/docker.sock "$name" docker info >/dev/null 2>&1 && break; sleep 1; done
docker save registry:2 busybox:1.37 -o "$work/images.tar"
docker exec -i -e DOCKER_HOST=unix:///var/run/docker.sock "$name" docker load -q <"$work/images.tar" >/dev/null
docker exec -i -e DOCKER_HOST=unix:///var/run/docker.sock "$name" sh -s <<'S'
set -e
docker run -d --name registry --restart always -p 127.0.0.1:5000:5000 registry:2 >/dev/null
sleep 2
# publish <repository> <version> [Dockerfile line]: a new image under the
# tag "latest" of the registry only; what the system has stays as it is.
cat >/usr/local/bin/publish <<'P'
#!/bin/sh
set -e
r=localhost:5000
printf 'FROM busybox:1.37\nENV APP_VERSION=%s FROM_IMAGE=%s\nLABEL org.opencontainers.image.version=%s\nEXPOSE 8080\nCMD ["sh","-c","trap exit TERM; echo version $APP_VERSION; while :; do sleep 1; done"]\n%s\n' "$2" "$2" "$2" "$3" |
  docker build -q -t "$r/staging:$1-$2" - >/dev/null
docker push -q "$r/staging:$1-$2" >/dev/null
t='Accept: application/vnd.oci.image.index.v1+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json'
rm -f /tmp/h /tmp/m
curl -s -D /tmp/h -H "$t" "http://$r/v2/staging/manifests/$1-$2" -o /tmp/m
type=$(tr -d '\r' </tmp/h | sed -n 's/^[Cc]ontent-[Tt]ype: //p')
for d in $(grep -o 'sha256:[0-9a-f]*' /tmp/m); do
  curl -s -o /dev/null -X POST "http://$r/v2/$1/blobs/uploads/?mount=$d&from=staging"
  # Manifests an index refers to.
  if curl -s -f -D /tmp/h2 -H "$t" "http://$r/v2/staging/manifests/$d" -o /tmp/m2 2>/dev/null; then
    for b in $(grep -o 'sha256:[0-9a-f]*' /tmp/m2); do curl -s -o /dev/null -X POST "http://$r/v2/$1/blobs/uploads/?mount=$b&from=staging"; done
    curl -s -f -X PUT -H "Content-Type: $(tr -d '\r' </tmp/h2 | sed -n 's/^[Cc]ontent-[Tt]ype: //p')" --data-binary @/tmp/m2 "http://$r/v2/$1/manifests/$d"
  fi
done
curl -s -f -X PUT -H "Content-Type: $type" --data-binary @/tmp/m "http://$r/v2/$1/manifests/latest"
docker rmi "$r/staging:$1-$2" >/dev/null
P
chmod 755 /usr/local/bin/publish
S
echo "$name: Docker $(docker exec -e DOCKER_HOST=unix:///var/run/docker.sock "$name" docker version --format '{{.Server.Version}}')"
