"""Text-only community data: bounded reads, no attachment storage."""
from sqlalchemy import BigInteger, Boolean, Integer, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column
from backend.admin_models import AdminBase

class ChatMessage(AdminBase):
    __tablename__ = 'community_messages'
    __table_args__ = (UniqueConstraint('user_id', 'client_id'),)
    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[str] = mapped_column(String(36), index=True)
    client_id: Mapped[str] = mapped_column(String(64))
    body: Mapped[str] = mapped_column(String(1500))
    created_at: Mapped[int] = mapped_column(BigInteger)
    deleted: Mapped[bool] = mapped_column(Boolean, default=False)

class ChatBlock(AdminBase):
    __tablename__ = 'community_blocks'
    user_id: Mapped[str] = mapped_column(String(36), primary_key=True)
    blocked_id: Mapped[str] = mapped_column(String(36), primary_key=True)

class ChatReport(AdminBase):
    __tablename__ = 'community_reports'
    user_id: Mapped[str] = mapped_column(String(36), primary_key=True)
    message_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    reason: Mapped[str] = mapped_column(String(300))
    created_at: Mapped[int] = mapped_column(BigInteger)
