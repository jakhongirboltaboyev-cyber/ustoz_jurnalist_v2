"""Read-only, offline cloud configuration gate for the existing Render deployment.

No dotenv loading, DB connection, Telegram request, migration, process control or
resource creation. Values are never returned or logged. Run this with a separately
prepared CLOUD environment, never by sourcing the running local server's files.
"""
import json
import os
from pathlib import Path
from sqlalchemy.engine import make_url
from backend.cloud_config import CloudSettings
from backend.cloud_start import server_options
from backend.cloud_transport import public_origin, RENDER_EDGE


def inspect_cloud_environment(values, *, web_root=None):
    errors, warnings = [], []
    # Report only fixed codes. Do not serialize validation exceptions or env values.
    try:
        settings = CloudSettings.from_environ(values)
    except Exception:
        settings = None
        errors.append('CLOUD_SETTINGS_INVALID')
    try:
        options = server_options(values)
        if options['proxy_headers'] or options['forwarded_allow_ips']:
            errors.append('PROXY_HEADERS_MUST_BE_DISABLED')
    except Exception:
        errors.append('CLOUD_RUNNER_INVALID')
    if values.get('CLOUD_TRANSPORT_MODE') != RENDER_EDGE or values.get('RENDER') != 'true':
        errors.append('EXPLICIT_RENDER_EDGE_MODE_REQUIRED')
    if settings:
        try:
            origin = public_origin(settings.mini_app_url)
            host = make_url(settings.database_url).host
            if origin.endswith('.trycloudflare.com'):
                errors.append('TEMPORARY_MINI_APP_ORIGIN_NOT_FOR_CLOUD')
            platform_url = values.get('RENDER_EXTERNAL_URL')
            if platform_url and public_origin(platform_url) != origin:
                errors.append('RENDER_PUBLIC_ORIGIN_MISMATCH')
            runtime = make_url(settings.database_url)
            ca = runtime.query.get('sslrootcert')
            if not isinstance(ca, str) or not ca or not Path(ca).is_file() or not os.access(ca, os.R_OK):
                errors.append('EXPLICIT_READABLE_DATABASE_CA_REQUIRED')
            if runtime.query.get('channel_binding') != 'require':
                warnings.append('DATABASE_CHANNEL_BINDING_NOT_REQUIRED')
            migration = values.get('MIGRATION_DATABASE_URL')
            if migration:
                from backend.cloud_config import validate_database_url
                try:
                    validate_database_url(migration)
                    target = make_url(migration)
                    if '-pooler.' in target.host:
                        errors.append('MIGRATION_REQUIRES_DIRECT_ENDPOINT')
                    if target.host != host.replace('-pooler.', '.') or target.database != runtime.database:
                        errors.append('RUNTIME_MIGRATION_TARGET_MISMATCH')
                except Exception:
                    errors.append('MIGRATION_TARGET_INVALID')
            else:
                warnings.append('MIGRATION_TARGET_NOT_PROVIDED_READINESS_NOT_VERIFIED')
        except Exception:
            errors.append('CLOUD_ORIGIN_OR_DATABASE_INVALID')
    mode = values.get('RUN_CLOUD_MIGRATIONS', '0')
    if mode not in ('0', '1'):
        errors.append('INVALID_MIGRATION_START_MODE')
    elif mode == '1':
        warnings.append('AUTOMATIC_MIGRATION_REQUIRES_SEPARATE_APPROVAL')
    if values.get('FORWARDED_ALLOW_IPS'):
        warnings.append('FORWARDED_ALLOW_IPS_IGNORED_BY_EXISTING_RUNNER')
    root = Path(web_root) if web_root is not None else Path(__file__).resolve().parent.parent / 'build/web'
    if not (root / 'index.html').is_file() or not (root / 'main.dart.js').is_file():
        errors.append('COMPILED_FLUTTER_WEB_REQUIRED')
    return {
        'status': 'blocked' if errors else 'configuration_valid',
        'errors': list(dict.fromkeys(errors)),
        'warnings': list(dict.fromkeys(warnings)),
        'network_checked': False,
        'database_ready_verified': False,
        'deployment_performed': False,
        'telegram_changed': False,
    }


def main():
    report = inspect_cloud_environment(os.environ)
    print(json.dumps(report, sort_keys=True))
    return 1 if report['errors'] else 0


if __name__ == '__main__':
    raise SystemExit(main())
