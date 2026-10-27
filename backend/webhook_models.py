"""Separate metadata: local Base.create_all never adds cloud webhook tables."""
from sqlalchemy import BigInteger, String
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class WebhookBase(DeclarativeBase):
    pass


class WebhookUpdate(WebhookBase):
    __tablename__ = 'telegram_updates'
    bot_id: Mapped[str] = mapped_column(String(32), primary_key=True)
    update_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    digest: Mapped[str] = mapped_column(String(64))
    completed_at: Mapped[int | None] = mapped_column(BigInteger, nullable=True)
    delivery: Mapped[str | None] = mapped_column(String(16), nullable=True)
