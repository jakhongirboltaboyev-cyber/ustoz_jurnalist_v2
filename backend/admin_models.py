"""Admin and RBAC database models.
Separate metadata so local Base.create_all continues to bootstrap only baseline tables.
"""
import time
from sqlalchemy import BigInteger, ForeignKey, JSON, String
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class AdminBase(DeclarativeBase):
    pass


class UserRole(AdminBase):
    __tablename__ = 'user_roles'
    user_id: Mapped[str] = mapped_column(String(36), primary_key=True)
    role: Mapped[str] = mapped_column(String(16), primary_key=True)
    granted_by: Mapped[str | None] = mapped_column(String(36), nullable=True)
    granted_at: Mapped[int] = mapped_column(BigInteger, default=lambda: int(time.time()))


class AdminAudit(AdminBase):
    __tablename__ = 'admin_audit'
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    actor_user_id: Mapped[str] = mapped_column(String(36), nullable=False)
    action: Mapped[str] = mapped_column(String(64), nullable=False)
    target_type: Mapped[str] = mapped_column(String(32), nullable=False)
    target_id: Mapped[str | None] = mapped_column(String(64), nullable=True)
    occurred_at: Mapped[int] = mapped_column(BigInteger, default=lambda: int(time.time()))
    metadata_redacted: Mapped[dict | None] = mapped_column(JSON, nullable=True)


class AdminContent(AdminBase):
    __tablename__ = 'admin_contents'
    content_key: Mapped[str] = mapped_column(String(64), primary_key=True)
    status: Mapped[str] = mapped_column(String(16), nullable=False, default='draft')  # 'draft', 'published', 'archived'
    payload: Mapped[dict] = mapped_column(JSON, nullable=False)
    updated_by: Mapped[str] = mapped_column(String(36), nullable=False)
    updated_at: Mapped[int] = mapped_column(BigInteger, default=lambda: int(time.time()))
