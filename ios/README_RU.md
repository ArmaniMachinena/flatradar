# Flatradar для iPhone → TestFlight

Нативная оболочка на SwiftUI с WKWebView. Внутри прототип v0.1: карта OpenStreetMap, радар, заявки, аналитика и остальные модули.
Приложение открывает защищённую паролем страницу проекта https://armanimachinena.github.io/flatradar/ — пароль вводится на телефоне. Ни пароля, ни открытого кода прототипа в сборке нет.

## Один раз (≈10 минут, как для «Кто это?»)
1. **developer.apple.com** → Certificates, IDs & Profiles → Identifiers → «+» → App IDs → App → Bundle ID `kz.machinena.flatradar`, описание Flatradar.
2. **App Store Connect** → Мои приложения → «+» → Новое приложение: iOS, имя **Flatradar**, язык русский, Bundle ID `kz.machinena.flatradar`, SKU `flatradar`.
   Скопируйте **Apple ID** приложения (число) и вставьте его в `codemagic.yaml` вместо `APP_STORE_APPLE_ID: 0`. Можно прислать мне — вставлю сам.
3. **Codemagic** → Add application → GitHub → `ArmaniMachinena/flatradar` → тип проекта: *Other* (используется codemagic.yaml).
4. **Codemagic** → Settings → Code signing identities → iOS provisioning profiles → *Fetch profiles* → профиль App Store для `kz.machinena.flatradar`. Назовите его **flatradar_appstore** (сертификат тот же: `Gagarinskoe_dist`).
6. Start new build → workflow «Flatradar — iOS → TestFlight». Дальше сборка запускается сама при каждом push в `main`, если изменились `ios/` или `codemagic.yaml`. Обновления самого прототипа (app.bin) попадают в приложение сразу, без новой сборки.

## Что есть в версии 0.1
- Радар: адрес, точка на карте или «Я здесь», радиус 10/20/30 км, карта и список синхронизированы.
- Объект: ссылка + ручные поля, дубликаты, «рядом» из OpenStreetMap (школы, детсады, магазины, станции).
- Заявки (канбан), отказы с причинами, просмотры с экраном сборов, файл календаря (.ics → «Поделиться» → Календарь).
- Аналитика: воронка, причины отказов, цены по районам, экспорт CSV.
- Полная стоимость на 12/24/36 мес., правовой навигатор, проверка текста на мошенничество, чек-лист документов.
- Данные хранятся только на телефоне.

Для TestFlight (внутренние тестировщики) ревью Apple не нужно. Для публикации в App Store будет MVP по ТЗ v1.0 с нативными экранами.
