import json
import sys

PACKAGE = 'kz.pulse.pulse_app'

source = sys.argv[1]
target = sys.argv[2]

try:
    with open(source, encoding='utf-8') as f:
        data = json.load(f)

    project = data['project_info']
    found = []
    chosen = None
    for client in data['client']:
        package = client['client_info']['android_client_info']['package_name']
        found.append(package)
        if package == PACKAGE:
            chosen = client

    if chosen is None:
        print('В google-services.json нет приложения с именем пакета ' + PACKAGE)
        print('Найдено: ' + ', '.join(found))
        print('Добавьте в Firebase Android-приложение с таким именем пакета и скачайте файл заново')
        sys.exit(1)

    lines = [
        "import 'package:firebase_core/firebase_core.dart';",
        '',
        'const FirebaseOptions firebaseOptions = FirebaseOptions(',
        "  apiKey: '" + chosen['api_key'][0]['current_key'] + "',",
        "  appId: '" + chosen['client_info']['mobilesdk_app_id'] + "',",
        "  messagingSenderId: '" + project['project_number'] + "',",
        "  projectId: '" + project['project_id'] + "',",
    ]
    bucket = project.get('storage_bucket')
    if bucket:
        lines.append("  storageBucket: '" + bucket + "',")
    lines.append(');')
    lines.append('')

    with open(target, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))
    print('firebase_options.dart создан, проект ' + project['project_id'])
except (KeyError, IndexError, ValueError) as e:
    print('Не удалось прочитать google-services.json: ' + repr(e))
    sys.exit(1)
