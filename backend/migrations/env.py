"""Run only through backend.cloud_migrate; URLs never enter INI/logs."""
from alembic import context
from backend.app import Base
from backend.webhook_models import WebhookBase
from backend.admin_models import AdminBase
from backend.apple_auth import AppleBase

connection = context.config.attributes.get('connection')
if connection is None:
    raise RuntimeError('Use python -m backend.cloud_migrate with explicit migration target')
context.configure(connection=connection,
                  target_metadata=[Base.metadata, WebhookBase.metadata, AdminBase.metadata, AppleBase.metadata], compare_type=True)
with context.begin_transaction():
    context.run_migrations()
