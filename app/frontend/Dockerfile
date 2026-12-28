# unprivileged-образ nginx работает не от root и слушает порт 8080
FROM nginxinc/nginx-unprivileged:1.27-alpine

ENV BACKEND_URL=http://backend:8000

# Шаблон конфига: переменные подставляются при старте контейнера
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY static/ /usr/share/nginx/html/

EXPOSE 8080
