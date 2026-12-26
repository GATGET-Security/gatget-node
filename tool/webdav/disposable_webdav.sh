#!/usr/bin/env bash
# Starts DISPOSABLE WebDAV servers in containers, for webdav_e2e_test.dart,
# and writes their throwaway passwords, ports and certificates into a
# directory:
#
#   disposable_webdav.sh <name> <output directory> [Nextcloud tag ...]
#
#   <name>-apache   Apache mod_dav: /dav/ to write, /ro/ to read, /digest/,
#                   /html/ without WebDAV, redirects below /to-*
#   <name>-nginx    nginx as it is installed: writes, but knows no PROPFIND
#   <name>-rclone   rclone serve webdav
#   <name>-sftpgo   SFTPGo
#   <name>-nc<tag>  Nextcloud with SQLite, also below /nextcloud
#
# All speak TLS with a certificate of a CA made for this run, on random ports
# of 127.0.0.1. Without tags: the current stable Nextcloud and version 31.
#
# GN_DAV_NETWORK names a Docker network if the usual one cannot be used.
# Remove everything with: docker ps -aqf name=^<name>- | xargs docker rm -f -v
set -euo pipefail
name=${1:?name}
out=${2:?output directory}
shift 2
tags=("$@")
[ ${#tags[@]} -gt 0 ] || tags=(stable 31)
case "$name" in gn-dav-*) ;; *) echo 'the name must start with gn-dav-' >&2; exit 1 ;; esac
umask 077
mkdir -p "$out/tls"
out=$(cd "$out" && pwd)
network=()
[ -z "${GN_DAV_NETWORK:-}" ] || network=(--network "$GN_DAV_NETWORK")
secret() { head -c 15 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
password=$(secret)
admin=$(secret)

# --- Certificates -------------------------------------------------------------
cd "$out/tls"
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 2 -subj '/CN=Throwaway Test CA' \
  -addext 'keyUsage=critical,keyCertSign,cRLSign' 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout leaf.key -out leaf.csr -subj '/CN=localhost' 2>/dev/null
printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\n' >ext.cnf
openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out leaf.pem -days 2 -extfile ext.cnf 2>/dev/null
rm leaf.csr ext.cnf ca.key
cd - >/dev/null
# The servers run as users of their own.
chmod 755 "$out/tls" && chmod 644 "$out/tls"/*.pem "$out/tls/leaf.key"
tls=(-v "$out/tls:/tls:ro")

{
  echo "PASSWORD=$password"
  echo "ADMIN_PASSWORD=$admin"
  echo "FINGERPRINT=$(openssl x509 -in "$out/tls/leaf.pem" -noout -fingerprint -sha256 | cut -d= -f2)"
} >"$out/server.env"
port() { echo "PORT_$2=$(docker port "$name-$1" "$3/tcp" | head -n1 | sed 's/.*://')" >>"$out/server.env"; }
start() { docker run -d "${network[@]}" "${tls[@]}" --name "$name-$1" "${@:2}" >/dev/null; }

# --- Apache mod_dav -----------------------------------------------------------
start apache -p 127.0.0.1::8443 --entrypoint sleep httpd:2.4 infinity
docker exec -i -e PASSWORD="$password" "$name-apache" bash -es <<'S'
mkdir -p /srv/dav /srv/ro /srv/digest /srv/html /srv/lock
echo 'only to read' >/srv/ro/file.txt
echo '<html><body>It works</body></html>' >/srv/html/index.html
htpasswd -bcB /srv/users tester "$PASSWORD" 2>/dev/null
printf 'tester:gatget:%s\n' "$(printf 'tester:gatget:%s' "$PASSWORD" | md5sum | cut -d' ' -f1)" >/srv/digests
chown -R www-data /srv/dav /srv/digest /srv/lock
cat >conf/httpd.conf <<'C'
ServerRoot /usr/local/apache2
ServerName localhost
Listen 8443
LoadModule mpm_event_module modules/mod_mpm_event.so
LoadModule unixd_module modules/mod_unixd.so
LoadModule authn_core_module modules/mod_authn_core.so
LoadModule authn_file_module modules/mod_authn_file.so
LoadModule authz_core_module modules/mod_authz_core.so
LoadModule authz_user_module modules/mod_authz_user.so
LoadModule auth_basic_module modules/mod_auth_basic.so
LoadModule auth_digest_module modules/mod_auth_digest.so
LoadModule alias_module modules/mod_alias.so
LoadModule dir_module modules/mod_dir.so
LoadModule mime_module modules/mod_mime.so
LoadModule ssl_module modules/mod_ssl.so
LoadModule dav_module modules/mod_dav.so
LoadModule dav_fs_module modules/mod_dav_fs.so
User www-data
Group www-data
ErrorLog /proc/self/fd/2
DavLockDB /srv/lock/db
SSLEngine on
SSLCertificateFile /tls/leaf.pem
SSLCertificateKeyFile /tls/leaf.key
DocumentRoot /srv/html
DirectoryIndex index.html
Redirect 302 /to-http http://localhost/dav
Redirect 302 /to-other https://other.invalid/dav
Redirect 301 /to-dav https://localhost/dav
Alias /dav /srv/dav
Alias /ro /srv/ro
Alias /digest /srv/digest
<Directory /srv/dav>
  Dav On
  DirectoryIndex disabled
  AuthType Basic
  AuthName gatget
  AuthUserFile /srv/users
  Require valid-user
</Directory>
<Directory /srv/ro>
  Dav On
  AuthType Basic
  AuthName gatget
  AuthUserFile /srv/users
  <Limit GET HEAD OPTIONS PROPFIND>
    Require valid-user
  </Limit>
  <LimitExcept GET HEAD OPTIONS PROPFIND>
    Require all denied
  </LimitExcept>
</Directory>
<Directory /srv/digest>
  Dav On
  AuthType Digest
  AuthName gatget
  AuthUserFile /srv/digests
  Require valid-user
</Directory>
<Directory /srv/html>
  Require all granted
</Directory>
C
httpd -k start
S
port apache APACHE 8443

# --- nginx --------------------------------------------------------------------
start nginx -p 127.0.0.1::8443 --entrypoint sleep nginx:stable-alpine 1000000
docker exec -i -e LINE="tester:$(openssl passwd -apr1 "$password")" "$name-nginx" sh -es <<'S'
mkdir -p /srv/dav && chown nginx /srv/dav && printf '%s\n' "$LINE" >/etc/nginx/users
cat >/etc/nginx/nginx.conf <<'C'
user nginx;
events {}
http {
  client_max_body_size 1m;
  server {
    listen 8443 ssl;
    ssl_certificate /tls/leaf.pem;
    ssl_certificate_key /tls/leaf.key;
    auth_basic gatget;
    auth_basic_user_file /etc/nginx/users;
    location / {
      root /srv/dav;
      dav_methods PUT DELETE MKCOL COPY MOVE;
      autoindex on;
    }
  }
}
C
nginx
S
port nginx NGINX 8443

# --- rclone -------------------------------------------------------------------
start rclone -p 127.0.0.1::8443 -e RCLONE_USER=tester -e RCLONE_PASS="$password" rclone/rclone \
  serve webdav /data --addr :8443 --cert /tls/leaf.pem --key /tls/leaf.key
port rclone RCLONE 8443

# --- SFTPGo -------------------------------------------------------------------
cat >"$out/sftpgo.json" <<J
{"users":[{"username":"tester","password":"$password","status":1,"home_dir":"/srv/sftpgo/data/tester","permissions":{"/":["*"]},"quota_size":10485760}]}
J
chmod 644 "$out/sftpgo.json"
start sftpgo -p 127.0.0.1::8443 -v "$out/sftpgo.json:/load.json:ro" \
  -e SFTPGO_WEBDAVD__BINDINGS__0__PORT=8443 -e SFTPGO_WEBDAVD__BINDINGS__0__ENABLE_HTTPS=true \
  -e SFTPGO_WEBDAVD__CERTIFICATE_FILE=/tls/leaf.pem -e SFTPGO_WEBDAVD__CERTIFICATE_KEY_FILE=/tls/leaf.key \
  -e SFTPGO_LOADDATA_FROM=/load.json -e SFTPGO_LOADDATA_MODE=1 drakkan/sftpgo:alpine
port sftpgo SFTPGO 8443

# --- Nextcloud ----------------------------------------------------------------
nextcloud() {
  local tag=$1 n="$name-nc$1"
  start "nc$tag" -p 127.0.0.1::8443 -e SQLITE_DATABASE=nextcloud -e NEXTCLOUD_ADMIN_USER=admin \
    -e NEXTCLOUD_ADMIN_PASSWORD="$admin" -e NEXTCLOUD_TRUSTED_DOMAINS='localhost 127.0.0.1' "nextcloud:$tag-apache"
  occ() { docker exec -i -u www-data -e OC_PASS="$password" -e NC_PASS="$password" "$n" php occ "$@"; }
  for _ in $(seq 120); do
    if occ status 2>/dev/null | grep -q 'installed: true' && docker exec "$n" pidof apache2 >/dev/null; then break; fi
    sleep 2
  done
  docker exec -i "$n" bash -es <<'S' >/dev/null
a2enmod -q ssl
cat >/etc/apache2/sites-enabled/tls.conf <<'C'
Listen 8443
<VirtualHost *:8443>
  DocumentRoot /var/www/html
  Alias /nextcloud /var/www/html
  ServerName localhost
  SSLEngine on
  SSLCertificateFile /tls/leaf.pem
  SSLCertificateKeyFile /tls/leaf.key
</VirtualHost>
C
apache2ctl graceful
S
  # Nothing in the home directories, no news from outside.
  occ config:system:set skeletondirectory --value '' >/dev/null
  occ config:system:set has_internet_connection --type boolean --value false >/dev/null
  occ app:disable firstrunwizard >/dev/null
  for u in alice bob quinn; do occ user:add --password-from-env "$u" >/dev/null; done
  occ user:setting alice settings email alice@example.invalid >/dev/null
  occ user:setting quinn files quota '5 MB' >/dev/null
  local key
  key=$(echo "$tag" | tr 'a-z.-' 'A-Z__')
  echo "APP_PASSWORD_$key=$(occ user:auth-tokens:add alice --password-from-env | tail -n1)" >>"$out/server.env"
  port "nc$tag" "NC_$key" 8443
  # Two directories of bob: alice may read one and add to nothing in it.
  docker exec -i -e P="$password" "$n" bash -es <<'S' >/dev/null
b=https://localhost:8443
c() { curl -sS --fail --cacert /tls/ca.pem -u "bob:$P" -H 'OCS-APIRequest: true' "$@"; }
for d in readonly shared; do
  c -X MKCOL "$b/remote.php/dav/files/bob/$d"
  echo "from bob" | c -T - "$b/remote.php/dav/files/bob/$d/note.txt"
done
c -d path=/readonly -d shareType=0 -d shareWith=alice -d permissions=1 "$b/ocs/v2.php/apps/files_sharing/api/v1/shares"
c -d path=/shared -d shareType=0 -d shareWith=alice -d permissions=15 "$b/ocs/v2.php/apps/files_sharing/api/v1/shares"
S
  echo "$n: $(occ status | grep versionstring | sed 's/.*: //')"
}
for t in "${tags[@]}"; do nextcloud "$t"; done
echo "NEXTCLOUDS=${tags[*]}" >>"$out/server.env"
echo "$name: ready, see $out/server.env"
