#!/bin/bash
set -euo pipefail
exec > >(tee /var/log/umc-boot.log) 2>&1

dnf install -y docker
systemctl enable --now docker

mkdir -p /opt/umc
cat > /opt/umc/swap.sh <<'SWAP'
#!/bin/bash
set -euo pipefail
REGION=ap-southeast-2
p() { aws ssm get-parameter --region $REGION --name "/umc/app/$1" --with-decryption \
        --query Parameter.Value --output text; }

IMAGE=$(p image)
aws ecr get-login-password --region $REGION \
  | docker login --username AWS --password-stdin "${IMAGE%%/*}"
docker pull "$IMAGE"

docker rm -f app >/dev/null 2>&1 || true
docker run -d --name app --restart unless-stopped -p 8080:8080 \
  -e DB_HOST="$(p db-host)" -e DB_PORT=3306 \
  -e DB_USER="$(p db-user)" -e DB_PASSWORD="$(p db-password)" \
  -e DB_NAME="$(p db-name)" -e DDL_AUTO=validate -e PORT=8080 \
  -e JWT_SECRET="$(p jwt-secret)" -e JWT_ACCESS_EXPIRATION=3600 \
  "$IMAGE"
SWAP
chmod +x /opt/umc/swap.sh

/opt/umc/swap.sh

# Grafana 파라미터가 없으면 앱만 띄우고 끝낸다. 값이 생긴 뒤 인스턴스를 바꾸면 Alloy가 붙는다.
if ! aws ssm get-parameter --region ap-southeast-2 --name /umc/app/gc-token --with-decryption >/dev/null 2>&1; then
  exit 0
fi

# 3. 관측 수집기 — 2주차 3.3
# 리전은 이 스택의 ap-southeast-2. 워크북 예시의 서울 리전을 그대로 쓰면 SSM을 못 읽는다.
gc() { aws ssm get-parameter --region ap-southeast-2 --name "/umc/app/$1" \
        --with-decryption --query Parameter.Value --output text; }

export GC_FLEET_URL=$(gc gc-fleet-url)
export GC_FLEET_USER=$(gc gc-fleet-user)
export GC_TOKEN=$(gc gc-token)
export GCLOUD_RW_API_KEY="$GC_TOKEN"
export GC_PROM_URL=$(gc gc-prom-url)
export GC_PROM_USER=$(gc gc-prom-user)
export MYSQL_DSN=$(gc mysql-dsn)
# Spring Boot Actuator. 안 넘기면 Alloy가 Node 기본값(127.0.0.1:3000/metrics)으로 긁는다.
export APP_METRICS_ADDR=127.0.0.1:8080
export APP_METRICS_PATH=/actuator/prometheus

mkdir -p /opt/alloy /var/lib/alloy
cat > /opt/alloy/config.alloy <<'ALLOY'
logging { level = "info" }

remotecfg {
  url = sys.env("GC_FLEET_URL")
  basic_auth {
    username = sys.env("GC_FLEET_USER")
    password = sys.env("GC_TOKEN")
  }
  id             = constants.hostname
  poll_frequency = "5m"
}
ALLOY

docker rm -f alloy >/dev/null 2>&1 || true
docker run -d --name alloy --restart unless-stopped \
  --network host --pid host \
  -v /:/rootfs:ro -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v /opt/alloy/config.alloy:/etc/alloy/config.alloy:ro \
  -v /var/lib/alloy:/var/lib/alloy \
  -e GC_FLEET_URL -e GC_FLEET_USER -e GC_TOKEN \
  -e GC_PROM_URL -e GC_PROM_USER -e MYSQL_DSN \
  -e GCLOUD_RW_API_KEY \
  -e APP_METRICS_ADDR -e APP_METRICS_PATH \
  grafana/alloy:v1.20.1 run --storage.path=/var/lib/alloy /etc/alloy/config.alloy
