# Лабораторная работа № 3. Ansible и Caddy

[Отчёт в PDF](report/Lab03-K3339.pdf) · [Редактируемый отчёт в Word](report/Lab03-K3339.docx)

Группа K3339. Локальный вариант 2а. Ansible и Caddy работают в одном учебном контейнере Debian 12. Для запуска нужны Docker с Compose и доступ к реестру образов и репозиториям Debian. Порты 18080 и 18443 должны быть свободны на localhost.

Из каталога, где находится compose.yaml, выполните:

```sh
docker compose up -d --build
docker compose exec lab ansible my_servers -m ping
docker compose exec lab ansible-playbook file_cycle.yml
docker compose exec lab ansible-playbook caddy_deploy.yml
docker compose exec lab ansible-playbook caddy_deploy.yml
docker compose exec lab sh verify.sh
```

Первый плейбук создаёт уникальный временный файл, проверяет начальное и новое содержимое, удаляет файл и проверяет его отсутствие. Второй устанавливает Caddy, записывает страницу и конфигурацию, запускает процесс под управлением Supervisor. При неизменных параметрах второй запуск роли должен показать changed=0 и failed=0.

Откройте https://lab03.localhost:18443/. Сертификат для локального имени подписывает учебный центр сертификации Caddy. verify.sh проверяет его по публичному корневому сертификату внутри контейнера. Для проверки с компьютера скопируйте только публичный сертификат и передайте его curl:

```sh
docker compose cp lab:/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt lab03-root.crt
curl --noproxy '*' --cacert lab03-root.crt --resolve lab03.localhost:18443:127.0.0.1 -i https://lab03.localhost:18443/
```

Для просмотра в Firefox используйте отдельный профиль. Импортируйте lab03-root.crt в раздел «Центры сертификации» этого профиля и разрешите доверие для идентификации веб-сайтов. HTTP-адрес для проверки перенаправления — http://lab03.localhost:18080/.

После проверки остановите стенд командой `docker compose down`. При создании нового контейнера Caddy выпустит новый локальный корневой сертификат. Открытые ключи, закрытые ключи и состояние сервера в комплект исходников не входят.
