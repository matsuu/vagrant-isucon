#!/bin/bash
set -ex

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends curl docker-compose-v2 docker.io git make snapd sudo
id isucon >/dev/null 2>&1 || useradd -m -s /bin/bash isucon
usermod -aG docker,sudo isucon
echo 'isucon ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-isucon
chmod 440 /etc/sudoers.d/90-isucon

set -ex

export HOME="/root"
GITDIR="/home/isucon/isucon2026-docker"

systemctl enable --now docker

# OrbStack環境では1回目は失敗するので最大2回実施する
snap install go --channel=1.26/stable --classic || snap install go --channel=1.26/stable --classic
. /etc/profile.d/apps-bin-path.sh

rm -rf ${GITDIR}
git clone --depth=1 https://github.com/isucon/isucon2026.git ${GITDIR}

# 開発用小規模データを生成する（本番のlargeはDBだけで約18GB）
go -C ${GITDIR}/webapp/datagen run . -scale small

# VMの外からもアクセスできるようにする
sed -i -e 's/- 127\.0\.0\.1:${ISUREAL_HTTP_PORT:-18090}:8080/- ${ISUREAL_HTTP_PORT:-18090}:8080/' ${GITDIR}/compose.yaml

(
  cd ${GITDIR}
  # 3サービスが同じイメージを並列exportすると失敗するため先に1回だけビルドする
  docker compose build app-asia
  docker compose up -d --wait
)

go -C ${GITDIR}/bench build -buildvcs=false -ldflags "-s -w" -o /home/isucon/bench .
chown -R isucon:isucon ${GITDIR} /home/isucon/bench

snap remove go

echo ok

