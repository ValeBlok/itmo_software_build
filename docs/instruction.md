# Как поднять стенд

## 1. Подготовить Terraform и DNS

Нужны Terraform **1.9+**, `kubectl`, Helm, SSH-доступ к ВМ и доступ к DNS-зонам. Для выпуска HTTPS-сертификатов понадобится Certbot.

Из корня репозитория:

```bash
cd terraform
cp secrets.auto.tfvars.example secrets.auto.tfvars
openssl rand -hex 32
```

1. Заполни `secrets.auto.tfvars` данными проекта и сервисного пользователя Selectel. Сгенерированное значение запиши в `cluster_token`.
2. Проверь `cluster.auto.tfvars`: регион, точное имя образа, CIDR, `server_url` и `tls_sans`. Проверь `flavor_id` обеих ВМ в `main.tf`: конфигурация должна быть доступна в выбранном регионе, а квоты проекта — хватать на обе ВМ. Если меняешь CIDR, проверь и приватные IP в `main.tf`.
3. Положи **публичный** SSH-ключ в `terraform/ssh_keys.pub`.
4. Если оставляешь текущий `server_url`, создай A-запись `master.vale-project.tech` → `10.10.0.11`. Имя должно разрешаться с воркера. Если DNS пока не готов, можно указать `server_url = "https://10.10.0.11:9345"` и добавить `10.10.0.11` в `tls_sans`.

Не коммить `secrets.auto.tfvars`, kubeconfig или локальный `terraform.tfstate`. Сохрани state: он нужен для дальнейшего управления ресурсами.

## 2. Создать ВМ и проверить RKE2

В каталоге `terraform/`:

```bash
terraform init
terraform validate
terraform plan
terraform apply
terraform output
```

После завершения cloud-init на мастере проверь RKE2:

```bash
export KUBECONFIG=/etc/rancher/rke2/rke2.yaml
kubectl get nodes -o wide
kubectl get pods -n kube-system
kubectl get ingressclass
```

Обе ноды (`app-s1` и `app-a1` при текущих настройках) должны быть `Ready`, а класс Ingress — `nginx`. Дальнейшие команды `kubectl` и Helm выполняй с kubeconfig этого кластера. Если работаешь со своего компьютера, можно скопировать `/etc/rancher/rke2/rke2.yaml` и использовать SSH-туннель на `127.0.0.1:6443`, не открывая Kubernetes API наружу.

Если воркер не появился, посмотри на нём `sudo journalctl -b -u rke2-agent -n 100 --no-pager` и проверь доступ к мастеру по `server_url` на порту `9345`. Если Cilium ждёт CRD, проверь `Events` у `cilium-operator`: при единственной ноде его запуск может блокировать taint мастера.

## 3. Подготовить базу и опубликовать образы

На **воркере**, указанном в `db.nodeSelector` в `deploy/values.yaml`:

```bash
sudo mkdir -p /opt/app-postgres
sudo chown 70:70 /opt/app-postgres
sudo chmod 700 /opt/app-postgres
```

UID/GID `70:70` — для используемого образа `postgres:16-alpine`. Если SELinux включён в режиме `Enforcing`, настрой метку каталога:

```bash
sudo semanage fcontext -a -t container_file_t '/opt/app-postgres(/.*)?'
sudo restorecon -Rv /opt/app-postgres
```

Затем создай namespace и Secret для БД, подставив свои логин и пароль:

```bash
kubectl create namespace app
kubectl -n app create secret generic app-db --from-literal=username='ЛОГИН' --from-literal=password='ПАРОЛЬ'
```

Убедись, что коммит с приложением и `.github/workflows/build-images.yml` запушен в `main`. Если образы `1.0.0` ещё не опубликованы и Git-тег свободен, выполни из репозитория:

```bash
git fetch origin main
git tag v1.0.0 origin/main
git push origin refs/tags/v1.0.0
```

Текущий workflow ждёт Git-тег **`v1.0.0` с `v`**, а в GHCR публикует образы с тегом **`1.0.0` без `v`**. Дождись успеха обеих сборок в GitHub Actions. Перед первым деплоем проверь, что версия из `deploy/values.yaml` опубликована для обоих образов.

Если пакеты GHCR приватные, создай отдельный Secret в namespace `app` (для чтения приватных пакетов GHCR подойдёт classic PAT с `read:packages` и доступом к пакетам):

```bash
kubectl -n app create secret docker-registry regcred \
  --docker-server=ghcr.io --docker-username='GITHUB_LOGIN' --docker-password='GHCR_TOKEN'
```

Укажи `imagePullSecrets: [{name: regcred}]` в `deploy/values.yaml` и запушь правку в `main`. Для публичных пакетов оставь `imagePullSecrets: []`.

## 4. Подготовить публичный адрес и TLS приложения

1. Создай A-запись `project.vblok.ru` → значение Terraform output `worker_public_ip`. Если используешь свой домен, измени `ingress.host` в `deploy/values.yaml` и запушь изменение в `main`.
2. Убедись, что ingress-nginx доступен через публичный IP воркера на TCP `80` и `443`. Порты базы и backend наружу открывать не нужно.
3. Выпусти сертификат для домена приложения. Когда Certbot попросит, создай указанную TXT-запись и дождись, пока она будет видна в DNS, прежде чем нажимать Enter:

```bash
sudo certbot certonly --manual --preferred-challenges dns -d project.vblok.ru
```

Создай Secret, совпадающий с `secretName` в шаблоне Ingress. Выполни команду там, где доступны файлы сертификата и настроен `kubectl` (при необходимости используй `sudo` с явно указанным `--kubeconfig`):

```bash
kubectl -n app create secret tls app-tls \
  --cert=/etc/letsencrypt/live/project.vblok.ru/fullchain.pem \
  --key=/etc/letsencrypt/live/project.vblok.ru/privkey.pem
```

Используй фактические пути из вывода Certbot. Приватный ключ не добавляй в Git. При ручной DNS-проверке сертификат сам не продлевается.

## 5. Установить Fleet и подключить `deploy/`

```bash
helm repo add fleet https://rancher.github.io/fleet-helm-charts/
helm repo update
helm upgrade --install fleet-crd fleet/fleet-crd -n cattle-fleet-system --create-namespace --wait
helm upgrade --install fleet fleet/fleet -n cattle-fleet-system --wait
kubectl get namespace fleet-local
```

Для приватного репозитория создай fine-grained PAT в GitHub с доступом только к нужному репозиторию и разрешением **Contents: Read-only**:

```bash
kubectl -n fleet-local create secret generic itmo-git-auth --type=kubernetes.io/basic-auth \
  --from-literal=username='GITHUB_LOGIN' --from-literal=password='GITHUB_READ_TOKEN'
```

Подключи нужный репозиторий. Для публичного репозитория убери `clientSecretName`:

```bash
kubectl apply -f - <<'EOF'
apiVersion: fleet.cattle.io/v1alpha1
kind: GitRepo
metadata:
  name: itmo-app
  namespace: fleet-local
spec:
  repo: https://github.com/ValeBlok/itmo_software_build.git
  branch: main
  clientSecretName: itmo-git-auth
  paths:
    - deploy
EOF
```

Проверь деплой:

```bash
kubectl -n fleet-local get gitrepo,bundle
kubectl -n app get pods,ingress
```

Открой `https://project.vblok.ru/`, создай задачу и обнови страницу, чтобы проверить сохранение в БД. Версию backend можно посмотреть на `https://project.vblok.ru/api/info`.

## 6. Выпустить следующую версию

Запушь изменение приложения в `main`, затем поставь релизный Git-тег на коммит с изменением, например:

```bash
git fetch origin main
git tag v2.0.0 origin/main
git push origin refs/tags/v2.0.0
```

После публикации обоих образов джоба `promote` сама обновит `image.tag` в `main`; Fleet применит изменение. **Вручную менять `image.tag` или запускать Helm для приложения не нужно.** Проверь новую версию в `/api/info`. Если `promote` не может запушить коммит, проверь правила защиты `main`: право `contents: write` их не обходит.

## 7. Поднять Grafana и оповещения (необязательно)

1. Направь A-запись `grafana.vblok.ru` на публичный IP воркера и выпусти для неё сертификат тем же способом, что и для приложения. Если меняешь домен, обнови `grafana.ingress.hosts` и `grafana.ingress.tls[].hosts` в `monitoring-values.yaml`.
2. Создай namespace и TLS Secret:

```bash
kubectl create namespace monitoring
kubectl -n monitoring create secret tls grafana-tls \
  --cert=/etc/letsencrypt/live/grafana.vblok.ru/fullchain.pem \
  --key=/etc/letsencrypt/live/grafana.vblok.ru/privkey.pem
```

3. Создай бота через BotFather, начни чат с ним и узнай `chat_id` через `getUpdates`. Запиши свой числовой `chat_id` в `monitoring-values.yaml`. Проверь `api_url`: оставь `https://telegram-api.veeroute.cloud`, только если используешь этот доверенный Bot API сервер; для обычного Telegram убери `api_url`. Создай Secret с токеном бота:

```bash
kubectl -n monitoring create secret generic alertmanager-telegram --from-literal=bot-token='ТОКЕН_БОТА'
```

4. Из корня репозитория скачай чарт и установи его с настройками мониторинга:

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm pull prometheus-community/kube-prometheus-stack --version 90.0.0
helm upgrade --install monitoring ./kube-prometheus-stack-90.0.0.tgz \
  -n monitoring -f monitoring-values.yaml
```

5. Открой `https://grafana.vblok.ru/`. Для стандартного логина `admin` пароль можно получить так:

```bash
kubectl -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 --decode; echo
```

   В **Explore** выбери **Prometheus** и выполни `up`. Если источник уже настроен, но в Explore не выбирается и Grafana предлагает **Install** для плагина Prometheus, установи плагин и обнови страницу. Для CPU и памяти подов открой **Kubernetes / Compute Resources / Namespace (Pods)** и выбери `app`. Диск воркера смотри в **Node Exporter / Nodes**.

6. Для проверки Telegram создай временное правило:

```bash
kubectl apply -f - <<'EOF'
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: telegram-test
  namespace: monitoring
  labels:
    release: monitoring
spec:
  groups:
    - name: telegram-test
      rules:
        - alert: TelegramTest
          expr: vector(1)
          labels:
            notify: telegram
          annotations:
            summary: "Проверка доставки уведомлений"
EOF
```

После получения сообщения удали правило: `kubectl -n monitoring delete prometheusrule telegram-test`. Для рабочего алерта используй отдельный `PrometheusRule` с меткой `notify: telegram` у самого алерта, например с выражением `kube_deployment_status_replicas_available{namespace="app",deployment="app-backend"} == 0` и `for: 2m`.
