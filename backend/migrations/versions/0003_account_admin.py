"""Account linking and admin RBAC migration."""
from alembic import op
import sqlalchemy as sa

revision = '0003_account_admin'
down_revision = '0002_webhook'
branch_labels = depends_on = None


def upgrade():
    bind = op.get_bind()
    insp = sa.inspect(bind)
    user_cols = [c['name'] for c in insp.get_columns('users')]
    if 'created_at' not in user_cols:
        op.add_column('users', sa.Column('created_at', sa.BigInteger(), server_default='0', nullable=False))
    if 'status' not in user_cols:
        op.add_column('users', sa.Column('status', sa.String(16), server_default='active', nullable=False))

    identity_cols = [c['name'] for c in insp.get_columns('auth_identities')]
    if 'linked_at' not in identity_cols:
        op.add_column('auth_identities', sa.Column('linked_at', sa.BigInteger(), server_default='0', nullable=False))

    tables = insp.get_table_names()
    if 'user_roles' not in tables:
        op.create_table(
            'user_roles',
            sa.Column('user_id', sa.String(36), primary_key=True),
            sa.Column('role', sa.String(16), primary_key=True),
            sa.Column('granted_by', sa.String(36), nullable=True),
            sa.Column('granted_at', sa.BigInteger(), nullable=False),
        )
    if 'admin_audit' not in tables:
        op.create_table(
            'admin_audit',
            sa.Column('id', sa.String(36), primary_key=True),
            sa.Column('actor_user_id', sa.String(36), nullable=False),
            sa.Column('action', sa.String(64), nullable=False),
            sa.Column('target_type', sa.String(32), nullable=False),
            sa.Column('target_id', sa.String(64), nullable=True),
            sa.Column('occurred_at', sa.BigInteger(), nullable=False),
            sa.Column('metadata_redacted', sa.JSON(), nullable=True),
        )
    if 'admin_contents' not in tables:
        op.create_table(
            'admin_contents',
            sa.Column('content_key', sa.String(64), primary_key=True),
            sa.Column('status', sa.String(16), nullable=False),
            sa.Column('payload', sa.JSON(), nullable=False),
            sa.Column('updated_by', sa.String(36), nullable=False),
            sa.Column('updated_at', sa.BigInteger(), nullable=False),
        )


def downgrade():
    raise RuntimeError('Account and Admin schema downgrade is disabled; restore a verified backup separately')
