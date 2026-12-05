#!/bin/bash
set -ex

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ansible curl git make python3 snapd sudo

install -D -m 0644 /dev/stdin /tmp/isucon2026-inventory <<'ISUCON2026_FILE_0'
[problem_servers]
localhost ansible_connection=local

[routers]
localhost ansible_connection=local
ISUCON2026_FILE_0
install -D -m 0644 /dev/stdin /etc/systemd/system/isucon-standalone-network.service <<'ISUCON2026_FILE_1'
[Unit]
Description=ISUReal standalone loopback addresses
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'for address in 127.1.0.2 127.1.0.10 127.2.0.2 127.2.0.10 127.3.0.2 127.3.0.10 127.4.0.2 127.4.0.10; do ip address replace $${address}/32 dev lo; done'

[Install]
WantedBy=multi-user.target
ISUCON2026_FILE_1
install -D -m 0644 /dev/stdin /etc/systemd/system/isureal-go@.service <<'ISUCON2026_FILE_2'
[Unit]
Description=ISUReal Go application (%i)
After=network-online.target isucon-standalone-network.service postgresql.service
Wants=network-online.target
Requires=isucon-standalone-network.service

[Service]
User=isucon
Group=isucon
WorkingDirectory=/home/isucon/webapp/go
EnvironmentFile=/home/isucon/env.sh
EnvironmentFile=/home/isucon/env-%i.sh
ExecStart=/home/isucon/webapp/go/isureal
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
ISUCON2026_FILE_2
install -D -m 0644 /dev/stdin /home/isucon/env-asia.sh <<'ISUCON2026_FILE_3'
ISUREAL_REGION=asia
ISUREAL_LISTEN_ADDRESS=127.1.0.10:8080
ISUCON2026_FILE_3
install -D -m 0644 /dev/stdin /home/isucon/env-europe.sh <<'ISUCON2026_FILE_4'
ISUREAL_REGION=europe
ISUREAL_LISTEN_ADDRESS=127.2.0.10:8080
ISUCON2026_FILE_4
install -D -m 0644 /dev/stdin /home/isucon/env-america.sh <<'ISUCON2026_FILE_5'
ISUREAL_REGION=america
ISUREAL_LISTEN_ADDRESS=127.3.0.10:8080
ISUCON2026_FILE_5
install -D -m 0644 /dev/stdin /etc/nginx/sites-available/isureal-standalone.conf <<'ISUCON2026_FILE_6'
server {
  listen 127.1.0.10:80;
  server_name _;
  client_max_body_size 32m;
  root /home/isucon/webapp/public;
  location /api/ {
    proxy_pass http://127.1.0.10:8080;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_buffering off;
    proxy_read_timeout 1h;
  }
  location / { try_files $uri /index.html; }
}
server {
  listen 127.2.0.10:80;
  server_name _;
  client_max_body_size 32m;
  root /home/isucon/webapp/public;
  location /api/ {
    proxy_pass http://127.2.0.10:8080;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_buffering off;
    proxy_read_timeout 1h;
  }
  location / { try_files $uri /index.html; }
}
server {
  listen 127.3.0.10:80;
  server_name _;
  client_max_body_size 32m;
  root /home/isucon/webapp/public;
  location /api/ {
    proxy_pass http://127.3.0.10:8080;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_buffering off;
    proxy_read_timeout 1h;
  }
  location / { try_files $uri /index.html; }
}
ISUCON2026_FILE_6
install -D -m 0644 /dev/stdin /etc/isucon/router.env <<'ISUCON2026_FILE_7'
ROUTER_PORTAL_ENDPOINT=http://127.0.0.1:18082
ROUTER_TEAM_NUMBER=1
ROUTER_STATUS_LISTEN_ADDRESS=127.0.0.1:18081
ROUTER_HTTP_LISTEN_ADDRESS=0.0.0.0:18090
ROUTER_UPSTREAM_PORT=80
ROUTER_APP1_SUBNET=127.1.0.0/24
ROUTER_APP1_REGION_LOCAL_IP=127.1.0.2
ROUTER_APP1_IP=127.1.0.10
ROUTER_APP2_SUBNET=127.2.0.0/24
ROUTER_APP2_REGION_LOCAL_IP=127.2.0.2
ROUTER_APP2_IP=127.2.0.10
ROUTER_APP3_SUBNET=127.3.0.0/24
ROUTER_APP3_REGION_LOCAL_IP=127.3.0.2
ROUTER_APP3_IP=127.3.0.10
ROUTER_DB1_SUBNET=127.4.0.0/24
ROUTER_DB1_REGION_LOCAL_IP=127.4.0.2
ROUTER_DB1_IP=127.4.0.10
ROUTER_SAME_REGION_DELAY=0s
ROUTER_AP_EU_DELAY=100ms
ROUTER_EU_US_DELAY=100ms
ROUTER_AP_US_DELAY=100ms
ISUCON2026_FILE_7
install -D -m 0644 /dev/stdin /etc/isucon/router-control.env <<'ISUCON2026_FILE_8'
ROUTER_CONTROL_TEAM_NUMBER=1
ROUTER_CONTROL_LISTEN_ADDRESS=127.0.0.1:18082
ROUTER_CONTROL_DEFAULT_COUNTRY=JP
ISUCON2026_FILE_8

set -ex

export HOME="/root"
GITDIR="/tmp/isucon2026"
ANSIBLEDIR="${GITDIR}/provisioning/ansible"

# OrbStack環境では1回目は失敗するので最大2回実施する
snap install go --channel=1.26/stable --classic || snap install go --channel=1.26/stable --classic
snap install node --channel=24/stable --classic || snap install node --channel=24/stable --classic
. /etc/profile.d/apps-bin-path.sh

rm -rf ${GITDIR}
git clone --depth=1 https://github.com/isucon/isucon2026.git ${GITDIR}

# RouterのdigestだけDockerを使わず、後でhostのRustでビルドする
sed -i -e 's/prepare_components: \[webapp, frontend, datagen, router, guard\]/prepare_components: [webapp, frontend, datagen, guard]/' ${ANSIBLEDIR}/group_vars/all.yml
sed -i -e 's/GOARCH: amd64/GOARCH: "{{ lookup('\''pipe'\'', '\''dpkg --print-architecture'\'') }}"/' ${ANSIBLEDIR}/prepare.yml
sed -i -e '/- envcheck/d' ${ANSIBLEDIR}/problem-server.yml
sed -i -e '/path: \/home\/isucon$/,/mode: "0755"/s/mode: "0755"/owner: isucon\n      group: isucon\n      mode: "0755"/' ${ANSIBLEDIR}/roles/isucon-user/tasks/main.yml
sed -i -e 's/-scale large/-scale small/' ${ANSIBLEDIR}/roles/webapp/tasks/data.yml

# amd64以外でも動作するように
sed -i -e "s/linux-amd64/linux-{{ 'amd64' if ansible_architecture == 'x86_64' else 'arm64' }}/" ${ANSIBLEDIR}/roles/golang/tasks/main.yml
sed -i -e 's/x86_64-unknown-linux-gnu/{{ ansible_architecture }}-unknown-linux-gnu/' ${ANSIBLEDIR}/roles/rust/tasks/main.yml ${ANSIBLEDIR}/roles/python/tasks/main.yml
sed -i -e "s/linux-x64/linux-{{ 'x64' if ansible_architecture == 'x86_64' else 'arm64' }}/g" ${ANSIBLEDIR}/roles/nodejs/tasks/main.yml

# 1台で3リージョンを動かすため、Go実装の待受アドレスを環境変数で指定可能にする
python3 - <<'PY'
from pathlib import Path
path = Path("/tmp/isucon2026/webapp/go/cmd/isureal/main.go")
source = path.read_text()
source = source.replace(
    'import "example.com/isureal-company/isureal"',
    'import (\n\t"os"\n\n\t"example.com/isureal-company/isureal"\n)',
)
source = source.replace(
    '\tif err := server.Start(":8080"); err != nil {',
    '\taddress := os.Getenv("ISUREAL_LISTEN_ADDRESS")\n\tif address == "" {\n\t\taddress = ":8080"\n\t}\n\tif err := server.Start(address); err != nil {',
)
path.write_text(source)
PY

(
  cd ${ANSIBLEDIR}
  ansible-playbook -i /tmp/isucon2026-inventory prepare.yml
  ansible-playbook -i /tmp/isucon2026-inventory problem-server.yml
)

# Routerとベンチマーカーもhost上でnativeビルドする
chown -R isucon:isucon ${GITDIR}
/home/isucon/local/go/bin/go -C ${GITDIR}/router build -buildvcs=false -trimpath -ldflags "-s -w" -o ${ANSIBLEDIR}/build/isureal-router ./cmd/router
/home/isucon/local/go/bin/go -C ${GITDIR}/router build -buildvcs=false -trimpath -ldflags "-s -w" -o ${ANSIBLEDIR}/build/isureal-router-control ./cmd/router-control
sudo -i -u isucon cargo build --release --locked --manifest-path ${GITDIR}/router/digest/Cargo.toml
cp ${GITDIR}/router/digest/target/release/isureal-digest ${ANSIBLEDIR}/build/isureal-digest
/home/isucon/local/go/bin/go -C ${GITDIR}/bench build -buildvcs=false -ldflags "-s -w" -o /home/isucon/bench .

# Routerが各リージョンのloopbackアドレスからinterfaceを解決できるようにする
sed -i -e 's/After=network-online.target/After=network-online.target isucon-standalone-network.service/' -e 's/Wants=network-online.target/Wants=network-online.target isucon-standalone-network.service/' ${ANSIBLEDIR}/roles/router/files/isureal-router.service

(
  cd ${ANSIBLEDIR}
  ansible-playbook -i /tmp/isucon2026-inventory router.yml
)

rm -f /etc/nginx/sites-enabled/isureal.conf
ln -s /etc/nginx/sites-available/isureal-standalone.conf /etc/nginx/sites-enabled/isureal-standalone.conf
cp /home/isucon/webapp/go/cmd/isureal/main.go ${GITDIR}/webapp/go/cmd/isureal/main.go
chown -R isucon:isucon /home/isucon/env-*.sh /home/isucon/bench

systemctl daemon-reload
systemctl enable --now isucon-standalone-network postgresql nginx
systemctl enable --now isureal-go@asia isureal-go@europe isureal-go@america
systemctl enable --now isureal-haproxy isureal-router-control isureal-router

cp -a ${GITDIR} /home/isucon/isucon2026
chown -R isucon:isucon /home/isucon/isucon2026
rm -rf ${GITDIR} /tmp/isucon2026-inventory

apt-get purge -y ansible
apt-get autoremove -y
snap remove node
snap remove go

echo ok

