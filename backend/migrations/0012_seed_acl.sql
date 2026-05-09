-- Базовый набор разрешений
INSERT INTO permissions (code, description) VALUES
    ('subscriber.read',     'Просмотр абонентов'),
    ('subscriber.write',    'Создание/изменение абонентов'),
    ('subscriber.delete',   'Удаление абонентов'),
    ('pbx.read',            'Просмотр АТС'),
    ('pbx.write',           'Создание/изменение АТС'),
    ('pbx.delete',          'Удаление АТС'),
    ('phone.read',          'Просмотр номеров и привязок'),
    ('phone.write',         'Создание/изменение номеров и привязок'),
    ('phone.delete',        'Удаление номеров и привязок'),
    ('billing.read',        'Просмотр счетов / платежей / задолженностей'),
    ('billing.write',       'Регистрация платежей и счетов'),
    ('installation.read',   'Просмотр очередей установки'),
    ('installation.write',  'Управление очередями установки'),
    ('public_phone.read',   'Просмотр общественных телефонов / таксофонов'),
    ('public_phone.write',  'Управление общественными телефонами'),
    ('reports.read',        'Запуск отчётных запросов (13 запросов из ТЗ)'),
    ('raw_sql.execute',     'Выполнение произвольных SQL-запросов (read-only роль)'),
    ('audit.read',          'Просмотр журнала аудита'),
    ('acl.manage',          'Управление пользователями, ролями и разрешениями');

-- Системные роли
INSERT INTO roles (name, description, is_system) VALUES
    ('superadmin', 'Полный доступ + управление ACL',                  TRUE),
    ('operator',   'Повседневные операции (без acl.manage и raw_sql)', TRUE),
    ('viewer',     'Только чтение',                                    TRUE);

-- superadmin → все разрешения
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.name = 'superadmin';

-- operator → всё кроме acl.manage и raw_sql.execute
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.name = 'operator'
  AND p.code NOT IN ('acl.manage', 'raw_sql.execute');

-- viewer → только *.read + audit.read
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r, permissions p
WHERE r.name = 'viewer'
  AND (p.code LIKE '%.read');
